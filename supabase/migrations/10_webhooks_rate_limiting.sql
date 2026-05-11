-- ============================================================
-- Migration 10: Database Webhooks + Rate Limiting
-- ============================================================

-- ─── Rate Limiting Table ────────────────────────────────────
-- Tracks request counts per identity per action window
create table if not exists public.rate_limit_log (
  id          bigserial primary key,
  identifier  text not null,              -- e.g. user_id or IP
  action      text not null,              -- e.g. 'login', 'payment_create'
  window_start timestamptz not null default date_trunc('minute', now()),
  request_count int not null default 1,
  created_at  timestamptz default now(),
  unique (identifier, action, window_start)
);

-- Prune entries older than 1 hour automatically
create or replace function public.prune_rate_limit_log()
returns void language plpgsql security definer as $$
begin
  delete from public.rate_limit_log
  where window_start < now() - interval '1 hour';
end;
$$;

-- Check + increment rate limit. Returns true if allowed, false if blocked.
-- limit_count = max requests per window (default 60 per minute).
create or replace function public.check_rate_limit(
  p_identifier text,
  p_action     text,
  p_limit      int default 60
) returns boolean language plpgsql security definer as $$
declare
  v_window timestamptz := date_trunc('minute', now());
  v_count  int;
begin
  insert into public.rate_limit_log (identifier, action, window_start, request_count)
  values (p_identifier, p_action, v_window, 1)
  on conflict (identifier, action, window_start)
  do update set request_count = rate_limit_log.request_count + 1;

  select request_count into v_count
  from public.rate_limit_log
  where identifier = p_identifier
    and action = p_action
    and window_start = v_window;

  return v_count <= p_limit;
end;
$$;

-- ─── Audit Log Table ────────────────────────────────────────
-- Immutable append-only audit trail for sensitive mutations
create table if not exists public.audit_log (
  id          bigserial primary key,
  table_name  text not null,
  operation   text not null,           -- INSERT | UPDATE | DELETE
  record_id   uuid,
  actor_id    uuid,
  old_data    jsonb,
  new_data    jsonb,
  created_at  timestamptz default now()
);

-- Generic audit trigger function
create or replace function public.audit_trigger_fn()
returns trigger language plpgsql security definer as $$
begin
  insert into public.audit_log (table_name, operation, record_id, actor_id, old_data, new_data)
  values (
    TG_TABLE_NAME,
    TG_OP,
    case when TG_OP = 'DELETE' then OLD.id else NEW.id end,
    auth.uid(),
    case when TG_OP in ('UPDATE','DELETE') then to_jsonb(OLD) else null end,
    case when TG_OP in ('INSERT','UPDATE') then to_jsonb(NEW) else null end
  );
  return coalesce(NEW, OLD);
end;
$$;

-- Attach audit triggers to sensitive tables
drop trigger if exists audit_payments on public.payments;
create trigger audit_payments
  after insert or update or delete on public.payments
  for each row execute function public.audit_trigger_fn();

drop trigger if exists audit_tenants on public.tenants;
create trigger audit_tenants
  after insert or update or delete on public.tenants
  for each row execute function public.audit_trigger_fn();

drop trigger if exists audit_rooms on public.rooms;
create trigger audit_rooms
  after insert or update or delete on public.rooms
  for each row execute function public.audit_trigger_fn();

-- ─── Webhook Outbox Table ───────────────────────────────────
-- Outbox pattern: events queued for delivery to external webhooks
create table if not exists public.webhook_events (
  id          uuid default uuid_generate_v4() primary key,
  event_type  text not null,             -- e.g. 'payment.created', 'tenant.added'
  payload     jsonb not null,
  status      text not null default 'pending'
              check (status in ('pending', 'delivered', 'failed')),
  attempts    int not null default 0,
  last_error  text,
  created_at  timestamptz default now(),
  delivered_at timestamptz
);

-- Automatically enqueue a webhook event on payment creation
create or replace function public.enqueue_payment_webhook()
returns trigger language plpgsql security definer as $$
begin
  insert into public.webhook_events (event_type, payload)
  values (
    'payment.' || lower(NEW.status),
    jsonb_build_object(
      'payment_id',    NEW.id,
      'tenant_id',     NEW.tenant_id,
      'landlord_id',   NEW.landlord_id,
      'amount',        NEW.amount,
      'status',        NEW.status,
      'billing_month', NEW.billing_month,
      'created_at',    NEW.created_at
    )
  );
  return NEW;
end;
$$;

drop trigger if exists on_payment_webhook on public.payments;
create trigger on_payment_webhook
  after insert or update of status on public.payments
  for each row execute function public.enqueue_payment_webhook();

-- Automatically enqueue a webhook event on new tenant
create or replace function public.enqueue_tenant_webhook()
returns trigger language plpgsql security definer as $$
begin
  insert into public.webhook_events (event_type, payload)
  values (
    'tenant.added',
    jsonb_build_object(
      'tenant_id',   NEW.id,
      'landlord_id', NEW.landlord_id,
      'room_id',     NEW.room_id,
      'created_at',  NEW.created_at
    )
  );
  return NEW;
end;
$$;

drop trigger if exists on_tenant_webhook on public.tenants;
create trigger on_tenant_webhook
  after insert on public.tenants
  for each row execute function public.enqueue_tenant_webhook();

-- ─── RLS for new tables ─────────────────────────────────────
alter table public.rate_limit_log enable row level security;
alter table public.audit_log       enable row level security;
alter table public.webhook_events  enable row level security;

-- Only service role can read/write these tables
create policy "service_only_rate_limit"  on public.rate_limit_log  using (false);
create policy "service_only_audit"       on public.audit_log        using (false);
create policy "service_only_webhooks"    on public.webhook_events   using (false);
