-- ============================================================
-- Migration 07: Views & Updated_at Triggers
-- ============================================================

-- Tenant billing summary
create or replace view public.tenant_billing_summary as
select
  t.id as tenant_id,
  t.user_id,
  t.room_id,
  r.room_number,
  r.monthly_rate as monthly_rent,
  count(p.id) filter (where p.status = 'Overdue') as overdue_count,
  coalesce(sum(p.amount_paid) filter (
    where date_trunc('month', p.paid_date) = date_trunc('month', now())
  ), 0) as total_paid,
  coalesce(sum(p.amount - coalesce(p.amount_paid, 0)) filter (
    where p.status in ('Pending', 'Partial')
  ), 0) as total_pending,
  coalesce(sum(p.amount - coalesce(p.amount_paid, 0)) filter (
    where p.status = 'Overdue'
  ), 0) as total_overdue,
  count(p.id) filter (where p.status in ('Pending', 'Overdue', 'Partial')) as pending_count,
  max(p.due_date)
    filter (where p.status in ('Pending', 'Overdue', 'Partial')) as next_due_date,
  coalesce((
    select ub.total_amount from public.utility_bills ub
    where ub.tenant_id = t.id
      and ub.utility_type = 'electricity'
      and ub.billing_month = to_char(now(), 'YYYY-MM')
  ), 0) as electric_bill_this_month,
  coalesce((
    select ub.total_amount from public.utility_bills ub
    where ub.tenant_id = t.id
      and ub.utility_type = 'water'
      and ub.billing_month = to_char(now(), 'YYYY-MM')
  ), 0) as water_bill_this_month
from public.tenants t
join public.rooms r on r.id = t.room_id
left join public.payments p on p.tenant_id = t.id
where t.is_active = true
group by t.id, t.user_id, t.room_id, r.room_number, r.monthly_rate;

-- Landlord dashboard summary with subscription
create or replace view public.landlord_dashboard_summary as
select
  r.landlord_id,
  count(distinct r.id) as total_rooms,
  count(distinct r.id) filter (where r.status = 'Occupied') as occupied_rooms,
  count(distinct r.id) filter (where r.status = 'Available') as available_rooms,
  count(distinct t.id) filter (where t.is_active = true) as active_tenants,
  coalesce(sum(p.amount_paid) filter (
    where date_trunc('month', p.paid_date) = date_trunc('month', now())
  ), 0) as revenue_collected,
  coalesce(sum(p.amount - coalesce(p.amount_paid, 0)) filter (
    where p.status = 'Pending'
      and date_trunc('month', p.due_date) = date_trunc('month', now())
  ), 0) as revenue_pending,
  coalesce(sum(p.amount - coalesce(p.amount_paid, 0)) filter (
    where p.status = 'Overdue'
  ), 0) as revenue_overdue,
  coalesce(sum(p.amount_paid) filter (
    where date_trunc('month', p.paid_date) = date_trunc('month', now())
  ), 0) as total_collected,
  coalesce(sum(p.amount - coalesce(p.amount_paid, 0)) filter (
    where p.status in ('Pending', 'Partial')
      and date_trunc('month', p.due_date) = date_trunc('month', now())
  ), 0) as total_pending,
  coalesce(sum(p.amount - coalesce(p.amount_paid, 0)) filter (
    where p.status = 'Overdue'
  ), 0) as total_overdue,
  count(p.id) filter (where p.status = 'Overdue') as overdue_payments,
  ls.status as subscription_status,
  sp.slug as subscription_plan,
  sp.name as subscription_name,
  sp.features as subscription_features,
  ls.current_period_end as subscription_renews_at
from public.rooms r
left join public.tenants t on t.room_id = r.id
left join public.payments p on p.landlord_id = r.landlord_id
left join public.landlord_subscriptions ls on ls.landlord_id = r.landlord_id
left join public.subscription_plans sp on sp.id = ls.plan_id
group by r.landlord_id, ls.status, sp.slug, sp.name, sp.features, ls.current_period_end;

-- Utility bill history per tenant
create or replace view public.utility_bill_history as
select
  ub.*,
  pr.full_name as tenant_name,
  r.room_number,
  pay.status as payment_status
from public.utility_bills ub
join public.tenants t on t.id = ub.tenant_id
join public.profiles pr on pr.id = t.user_id
join public.rooms r on r.id = ub.room_id
left join public.payments pay on pay.id = ub.payment_id;

-- Auto updated_at function and triggers
create or replace function public.set_updated_at()
returns trigger as $$
begin new.updated_at = now(); return new; end;
$$ language plpgsql;

create trigger set_updated_at before update on public.profiles             for each row execute function public.set_updated_at();
create trigger set_updated_at before update on public.rooms                for each row execute function public.set_updated_at();
create trigger set_updated_at before update on public.tenants              for each row execute function public.set_updated_at();
create trigger set_updated_at before update on public.payments             for each row execute function public.set_updated_at();
create trigger set_updated_at before update on public.utility_bills        for each row execute function public.set_updated_at();
create trigger set_updated_at before update on public.maintenance_requests for each row execute function public.set_updated_at();
create trigger set_updated_at before update on public.utility_rate_configs for each row execute function public.set_updated_at();
create trigger set_updated_at before update on public.landlord_subscriptions for each row execute function public.set_updated_at();
