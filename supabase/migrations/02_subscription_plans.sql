-- ============================================================
-- Migration 02: Subscription Plans
-- ============================================================

create table public.subscription_plans (
  id             uuid default uuid_generate_v4() primary key,
  name           text not null unique,
  slug           text not null unique,
  price_monthly  numeric(10,2) not null default 0,
  max_rooms      int,
  max_tenants    int,
  features       jsonb not null default '{}',
  is_active      boolean default true,
  created_at     timestamptz default now()
);

insert into public.subscription_plans (name, slug, price_monthly, max_rooms, max_tenants, features) values
  ('Basic',      'basic',      0,      5,    5,    '{"utility_billing":false,"reports":false,"pdf_soa":false,"multi_property":false}'),
  ('Pro',        'pro',        499.00, 30,   30,   '{"utility_billing":true,"reports":true,"pdf_soa":true,"multi_property":false}'),
  ('Enterprise', 'enterprise', 999.00, null, null, '{"utility_billing":true,"reports":true,"pdf_soa":true,"multi_property":true}');

create table public.landlord_subscriptions (
  id                    uuid default uuid_generate_v4() primary key,
  landlord_id           uuid references public.profiles(id) on delete cascade not null unique,
  plan_id               uuid references public.subscription_plans(id) not null,
  status                text not null default 'active'
                        check (status in ('active', 'cancelled', 'past_due', 'trialing', 'expired')),
  billing_cycle         text not null default 'monthly'
                        check (billing_cycle in ('monthly', 'annual')),
  current_period_start  date not null default current_date,
  current_period_end    date not null default (current_date + interval '1 month'),
  trial_end             date,
  paymongo_subscription_id text,
  cancelled_at          timestamptz,
  created_at            timestamptz default now(),
  updated_at            timestamptz default now()
);

create table public.subscription_invoices (
  id              uuid default uuid_generate_v4() primary key,
  landlord_id     uuid references public.profiles(id) on delete cascade not null,
  subscription_id uuid references public.landlord_subscriptions(id) not null,
  amount          numeric(10,2) not null,
  status          text not null default 'pending'
                  check (status in ('pending', 'paid', 'failed', 'voided')),
  due_date        date not null,
  paid_at         timestamptz,
  paymongo_payment_id text,
  invoice_number  text unique,
  created_at      timestamptz default now()
);

create or replace function public.assign_default_subscription()
returns trigger as $$
declare
  basic_plan_id uuid;
begin
  if new.role = 'landlord' then
    select id into basic_plan_id from public.subscription_plans where slug = 'basic';
    insert into public.landlord_subscriptions (landlord_id, plan_id)
    values (new.id, basic_plan_id);
  end if;
  return new;
end;
$$ language plpgsql security definer;

create trigger on_landlord_created
  after insert on public.profiles
  for each row execute function public.assign_default_subscription();
