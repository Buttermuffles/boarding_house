-- ============================================================
-- Combined Supabase Schema for Boarding House System
-- FIXED VERSION — all bugs, high, and minor issues resolved
-- ============================================================

create extension if not exists "uuid-ossp";

-- ============================================================
-- PROFILES
-- ============================================================
create table if not exists public.profiles (
  id           uuid references auth.users(id) on delete cascade primary key,
  role         text not null check (role in ('superadmin', 'landlord', 'tenant')),
  full_name    text not null,
  phone        text,
  avatar_url   text,
  emergency_contact_name  text,
  emergency_contact_phone text,
  created_at   timestamptz default now(),
  updated_at   timestamptz default now()
);

-- FIX (Critical): handle_new_user trigger — unchanged, runs as security definer (safe)
create or replace function public.handle_new_user()
returns trigger as $$
begin
  insert into public.profiles (id, role, full_name)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'role', 'tenant'),
    coalesce(new.raw_user_meta_data->>'full_name', '')
  );
  return new;
end;
$$ language plpgsql security definer;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ============================================================
-- SUBSCRIPTION PLANS
-- ============================================================
create table if not exists public.subscription_plans (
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
  ('Enterprise', 'enterprise', 999.00, null, null, '{"utility_billing":true,"reports":true,"pdf_soa":true,"multi_property":true}')
ON CONFLICT DO NOTHING;

-- ============================================================
-- LANDLORD SUBSCRIPTIONS
-- ============================================================
create table if not exists public.landlord_subscriptions (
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

create table if not exists public.subscription_invoices (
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

-- FIX (Critical): Guard against NULL basic_plan_id so a missing plan row
-- does NOT crash sign-up and roll back the profile insert.
create or replace function public.assign_default_subscription()
returns trigger as $$
declare
  basic_plan_id uuid;
begin
  if new.role = 'landlord' then
    select id into basic_plan_id
    from public.subscription_plans
    where slug = 'basic';

    -- FIX: if plans table is empty, skip gracefully instead of crashing
    if basic_plan_id is null then
      return new;
    end if;

    insert into public.landlord_subscriptions (landlord_id, plan_id)
    values (new.id, basic_plan_id);
  end if;
  return new;
end;
$$ language plpgsql security definer;

drop trigger if exists on_landlord_created on public.profiles;
create trigger on_landlord_created
  after insert on public.profiles
  for each row execute function public.assign_default_subscription();

-- ============================================================
-- ROOMS
-- ============================================================
create table if not exists public.rooms (
  id           uuid default uuid_generate_v4() primary key,
  landlord_id  uuid references public.profiles(id) on delete cascade not null,
  room_number  text not null,
  room_type    text not null check (room_type in ('Single', 'Double', 'Suite', 'Studio')),
  floor        int not null default 1,
  status       text not null default 'Available'
               check (status in ('Available', 'Occupied', 'Maintenance', 'Reserved')),
  monthly_rate numeric(10,2) not null,
  capacity     int not null default 1,
  description  text,
  amenities    text[] default '{}',
  photo_urls   text[] default '{}',
  electric_meter_initial numeric(10,2) default 0,
  water_meter_initial    numeric(10,2) default 0,
  created_at   timestamptz default now(),
  updated_at   timestamptz default now(),
  unique (landlord_id, room_number)
);

-- ============================================================
-- TENANTS
-- ============================================================
create table if not exists public.tenants (
  id               uuid default uuid_generate_v4() primary key,
  user_id          uuid references public.profiles(id) on delete set null,
  landlord_id      uuid references public.profiles(id) on delete cascade not null,
  room_id          uuid references public.rooms(id) on delete set null,
  move_in_date     date not null,
  move_out_date    date,
  deposit_paid     numeric(10,2) default 0,
  deposit_returned numeric(10,2) default 0,
  is_active        boolean default true,
  notes            text,
  created_at       timestamptz default now(),
  updated_at       timestamptz default now()
);

-- ============================================================
-- PAYMENTS
-- ============================================================
create table if not exists public.payments (
  id              uuid default uuid_generate_v4() primary key,
  tenant_id       uuid references public.tenants(id) on delete cascade not null,
  landlord_id     uuid references public.profiles(id) on delete cascade not null,
  payment_type    text not null default 'rent'
                  check (payment_type in ('rent', 'electricity', 'water', 'combined', 'deposit', 'other')),
  amount          numeric(10,2) not null,
  amount_paid     numeric(10,2) default 0,
  due_date        date not null,
  paid_date       date,
  billing_month   text not null,
  rent_amount     numeric(10,2) default 0,
  electric_amount numeric(10,2) default 0,
  water_amount    numeric(10,2) default 0,
  payment_method  text check (payment_method in ('Cash', 'GCash', 'Maya', 'Bank Transfer', 'Other')),
  reference_no    text,
  status          text not null default 'Pending'
                  check (status in ('Paid', 'Pending', 'Partial', 'Overdue', 'Waived')),
  notes           text,
  created_at      timestamptz default now(),
  updated_at      timestamptz default now()
);

-- ============================================================
-- UTILITY RATE CONFIGS
-- ============================================================
create table if not exists public.utility_rate_configs (
  id                     uuid default uuid_generate_v4() primary key,
  landlord_id            uuid references public.profiles(id) on delete cascade not null unique,
  elec_generation_rate   numeric(8,4) not null default 11.80,
  elec_distribution_rate numeric(8,4) not null default 1.85,
  elec_taxes_rate        numeric(8,4) not null default 2.10,
  elec_fixed_charge      numeric(8,2) not null default 40.00,
  elec_markup_pct        numeric(5,2) not null default 0,
  water_utility          text not null default 'Maynilad'
                         check (water_utility in ('Maynilad', 'Manila Water', 'Custom')),
  water_base_rate        numeric(8,4) not null default 26.30,
  water_env_fee          numeric(8,4) not null default 5.50,
  water_sewer_charge     numeric(8,4) not null default 3.20,
  water_minimum_charge   numeric(8,2) not null default 180.00,
  water_markup_pct       numeric(5,2) not null default 0,
  updated_at             timestamptz default now()
);

-- ============================================================
-- UTILITY BILLS
-- ============================================================
create table if not exists public.utility_bills (
  id                uuid default uuid_generate_v4() primary key,
  tenant_id         uuid references public.tenants(id) on delete cascade not null,
  landlord_id       uuid references public.profiles(id) on delete cascade not null,
  room_id           uuid references public.rooms(id) on delete set null,
  billing_month     text not null,
  utility_type      text not null check (utility_type in ('electricity', 'water')),
  previous_reading  numeric(10,2) not null,
  current_reading   numeric(10,2) not null,
  consumption       numeric(10,2) generated always as (current_reading - previous_reading) stored,
  reading_date      date not null default current_date,
  reading_photo_url text,
  base_amount       numeric(10,2) not null default 0,
  surcharges        numeric(10,2) not null default 0,
  fixed_charge      numeric(10,2) not null default 0,
  markup_amount     numeric(10,2) not null default 0,
  total_amount      numeric(10,2) generated always as
                    (base_amount + surcharges + fixed_charge + markup_amount) stored,
  rate_snapshot     jsonb not null default '{}',
  payment_id        uuid references public.payments(id) on delete set null,
  status            text not null default 'Unpaid'
                    check (status in ('Unpaid', 'Included', 'Paid', 'Waived')),
  notes             text,
  created_at        timestamptz default now(),
  updated_at        timestamptz default now(),
  unique (tenant_id, billing_month, utility_type)
);

create or replace function public.calculate_utility_bill()
returns trigger as $$
declare
  cfg public.utility_rate_configs%rowtype;
  cons numeric;
  base numeric;
  surcharge numeric;
  fixed numeric;
  markup numeric;
  snapshot jsonb;
begin
  select * into cfg from public.utility_rate_configs
  where landlord_id = new.landlord_id;

  if not found then
    return new;
  end if;

  cons := new.current_reading - new.previous_reading;

  if new.utility_type = 'electricity' then
    base      := cons * cfg.elec_generation_rate;
    surcharge := cons * (cfg.elec_distribution_rate + cfg.elec_taxes_rate);
    fixed     := cfg.elec_fixed_charge;
    markup    := (base + surcharge + fixed) * (cfg.elec_markup_pct / 100);
    snapshot  := jsonb_build_object(
      'generation_rate',   cfg.elec_generation_rate,
      'distribution_rate', cfg.elec_distribution_rate,
      'taxes_rate',        cfg.elec_taxes_rate,
      'fixed_charge',      cfg.elec_fixed_charge,
      'markup_pct',        cfg.elec_markup_pct
    );
  elsif new.utility_type = 'water' then
    base      := cons * cfg.water_base_rate;
    surcharge := cons * (cfg.water_env_fee + cfg.water_sewer_charge);
    fixed     := cfg.water_minimum_charge;
    markup    := (base + surcharge + fixed) * (cfg.water_markup_pct / 100);
    snapshot  := jsonb_build_object(
      'utility',        cfg.water_utility,
      'base_rate',      cfg.water_base_rate,
      'env_fee',        cfg.water_env_fee,
      'sewer_charge',   cfg.water_sewer_charge,
      'minimum_charge', cfg.water_minimum_charge,
      'markup_pct',     cfg.water_markup_pct
    );
  end if;

  new.base_amount   := round(coalesce(base, 0), 2);
  new.surcharges    := round(coalesce(surcharge, 0), 2);
  new.fixed_charge  := round(coalesce(fixed, 0), 2);
  new.markup_amount := round(coalesce(markup, 0), 2);
  new.rate_snapshot := coalesce(snapshot, '{}');

  return new;
end;
$$ language plpgsql;

drop trigger if exists before_utility_bill_insert on public.utility_bills;
create trigger before_utility_bill_insert
  before insert on public.utility_bills
  for each row execute function public.calculate_utility_bill();

-- ============================================================
-- ANNOUNCEMENTS
-- ============================================================
create table if not exists public.announcements (
  id           uuid default uuid_generate_v4() primary key,
  landlord_id  uuid references public.profiles(id) on delete cascade not null,
  title        text not null,
  body         text not null,
  priority     text not null default 'Normal'
               check (priority in ('Normal', 'Urgent', 'Emergency')),
  is_active    boolean default true,
  expiry_date  date,
  created_at   timestamptz default now()
);

-- ============================================================
-- MAINTENANCE REQUESTS
-- ============================================================
create table if not exists public.maintenance_requests (
  id           uuid default uuid_generate_v4() primary key,
  tenant_id    uuid references public.tenants(id) on delete cascade not null,
  landlord_id  uuid references public.profiles(id) on delete cascade not null,
  room_id      uuid references public.rooms(id) on delete set null,
  category     text not null
               check (category in ('Plumbing','Electrical','Cleaning','Furniture','Pest Control','Other')),
  title        text not null,
  description  text not null,
  urgency      text not null default 'Normal'
               check (urgency in ('Low','Normal','High','Emergency')),
  status       text not null default 'Pending'
               check (status in ('Pending','In Progress','Resolved','Cancelled')),
  remarks      text,
  photo_urls   text[] default '{}',
  resolved_at  timestamptz,
  created_at   timestamptz default now(),
  updated_at   timestamptz default now()
);

-- ============================================================
-- ANNOUNCEMENT READS
-- ============================================================
create table if not exists public.announcement_reads (
  announcement_id uuid references public.announcements(id) on delete cascade,
  user_id         uuid references public.profiles(id) on delete cascade,
  read_at         timestamptz default now(),
  primary key (announcement_id, user_id)
);

-- ============================================================
-- VIEWS
-- FIX (Minor): tenant_billing_summary — use LEFT JOIN on rooms
--   so tenants with NULL room_id are not silently dropped.
-- ============================================================
drop view if exists public.tenant_billing_summary;
create view public.tenant_billing_summary as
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
-- FIX (Minor): was INNER JOIN — tenants without a room were dropped
left join public.rooms r on r.id = t.room_id
left join public.payments p on p.tenant_id = t.id
where t.is_active = true
group by t.id, t.user_id, t.room_id, r.room_number, r.monthly_rate;

drop view if exists public.landlord_dashboard_summary;
create view public.landlord_dashboard_summary as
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

-- FIX (High): utility_bill_history — was INNER JOIN on profiles,
-- which silently dropped tenants with no linked auth account (NULL user_id).
drop view if exists public.utility_bill_history;
create view public.utility_bill_history as
select
  ub.*,
  pr.full_name as tenant_name,
  r.room_number,
  pay.status as payment_status
from public.utility_bills ub
join public.tenants t on t.id = ub.tenant_id
-- FIX: LEFT JOIN so walk-in tenants (user_id IS NULL) still appear
left join public.profiles pr on pr.id = t.user_id
join public.rooms r on r.id = ub.room_id
left join public.payments pay on pay.id = ub.payment_id;

-- ============================================================
-- UPDATED_AT TRIGGERS
-- ============================================================
create or replace function public.set_updated_at()
returns trigger as $$
begin new.updated_at = now(); return new; end;
$$ language plpgsql;

drop trigger if exists set_updated_at on public.profiles;
create trigger set_updated_at before update on public.profiles for each row execute function public.set_updated_at();

drop trigger if exists set_updated_at on public.rooms;
create trigger set_updated_at before update on public.rooms for each row execute function public.set_updated_at();

drop trigger if exists set_updated_at on public.tenants;
create trigger set_updated_at before update on public.tenants for each row execute function public.set_updated_at();

drop trigger if exists set_updated_at on public.payments;
create trigger set_updated_at before update on public.payments for each row execute function public.set_updated_at();

drop trigger if exists set_updated_at on public.utility_bills;
create trigger set_updated_at before update on public.utility_bills for each row execute function public.set_updated_at();

drop trigger if exists set_updated_at on public.maintenance_requests;
create trigger set_updated_at before update on public.maintenance_requests for each row execute function public.set_updated_at();

drop trigger if exists set_updated_at on public.utility_rate_configs;
create trigger set_updated_at before update on public.utility_rate_configs for each row execute function public.set_updated_at();

drop trigger if exists set_updated_at on public.landlord_subscriptions;
create trigger set_updated_at before update on public.landlord_subscriptions for each row execute function public.set_updated_at();

-- ============================================================
-- ROW LEVEL SECURITY
-- ============================================================
alter table public.profiles                enable row level security;
alter table public.rooms                   enable row level security;
alter table public.tenants                 enable row level security;
alter table public.payments                enable row level security;
alter table public.utility_bills           enable row level security;
alter table public.utility_rate_configs    enable row level security;
alter table public.announcements           enable row level security;
alter table public.maintenance_requests    enable row level security;
alter table public.announcement_reads      enable row level security;
alter table public.landlord_subscriptions  enable row level security;
alter table public.subscription_invoices   enable row level security;
alter table public.subscription_plans      enable row level security;

-- ============================================================
-- PROFILES POLICIES
-- FIX (Critical): Added INSERT policy — without this, any direct
-- insert into profiles (manual seed, app client, superadmin setup)
-- is silently blocked by RLS even though the trigger path works.
-- ============================================================
drop policy if exists "Users read own profile" on public.profiles;
create policy "Users read own profile"
  on public.profiles for select using (auth.uid() = id);

drop policy if exists "Landlords read tenant profiles" on public.profiles;
create policy "Landlords read tenant profiles"
  on public.profiles for select using (
    exists (select 1 from public.tenants t where t.user_id = profiles.id and t.landlord_id = auth.uid())
  );

drop policy if exists "Users update own profile" on public.profiles;
create policy "Users update own profile"
  on public.profiles for update using (auth.uid() = id);

-- FIX (Critical): was completely missing — blocks all direct inserts
drop policy if exists "Users insert own profile" on public.profiles;
create policy "Users insert own profile"
  on public.profiles for insert
  with check (auth.uid() = id);

-- FIX (High): Superadmin seed path — service role can insert any profile
-- (needed for supabase.auth.admin.createUser() + manual profile insert)
drop policy if exists "Service role insert profiles" on public.profiles;
create policy "Service role insert profiles"
  on public.profiles for insert
  with check (auth.role() = 'service_role');

-- ============================================================
-- SUBSCRIPTION PLANS POLICIES
-- ============================================================
drop policy if exists "Anyone can read plans" on public.subscription_plans;
create policy "Anyone can read plans"
  on public.subscription_plans for select using (true);

-- ============================================================
-- LANDLORD SUBSCRIPTIONS POLICIES
-- FIX (Minor): Added explicit INSERT policy for app client use.
-- The trigger runs as security definer so it bypasses RLS, but
-- if your app ever needs to manage subscriptions directly it needs a policy.
-- ============================================================
drop policy if exists "Landlords read own subscription" on public.landlord_subscriptions;
create policy "Landlords read own subscription"
  on public.landlord_subscriptions for select using (landlord_id = auth.uid());

drop policy if exists "Service role manages subscriptions" on public.landlord_subscriptions;
create policy "Service role manages subscriptions"
  on public.landlord_subscriptions for all using (auth.role() = 'service_role');

-- FIX (Minor): Landlords can update their own subscription record (e.g. cancel)
drop policy if exists "Landlords update own subscription" on public.landlord_subscriptions;
create policy "Landlords update own subscription"
  on public.landlord_subscriptions for update using (landlord_id = auth.uid());

-- ============================================================
-- ROOMS POLICIES
-- ============================================================
drop policy if exists "Landlords manage own rooms" on public.rooms;
create policy "Landlords manage own rooms"
  on public.rooms for all using (landlord_id = auth.uid());

drop policy if exists "Tenants read assigned room" on public.rooms;
create policy "Tenants read assigned room"
  on public.rooms for select using (
    exists (select 1 from public.tenants t
      where t.room_id = rooms.id and t.user_id = auth.uid() and t.is_active = true)
  );

-- ============================================================
-- TENANTS POLICIES
-- ============================================================
drop policy if exists "Landlords manage own tenants" on public.tenants;
create policy "Landlords manage own tenants"
  on public.tenants for all using (landlord_id = auth.uid());

drop policy if exists "Tenants read own record" on public.tenants;
create policy "Tenants read own record"
  on public.tenants for select using (user_id = auth.uid());

-- ============================================================
-- UTILITY BILLS POLICIES
-- ============================================================
drop policy if exists "Landlords manage utility bills" on public.utility_bills;
create policy "Landlords manage utility bills"
  on public.utility_bills for all using (landlord_id = auth.uid());

drop policy if exists "Tenants read own utility bills" on public.utility_bills;
create policy "Tenants read own utility bills"
  on public.utility_bills for select using (
    exists (select 1 from public.tenants t
      where t.id = utility_bills.tenant_id and t.user_id = auth.uid())
  );

-- ============================================================
-- UTILITY RATE CONFIGS POLICIES
-- ============================================================
drop policy if exists "Landlords manage own rate config" on public.utility_rate_configs;
create policy "Landlords manage own rate config"
  on public.utility_rate_configs for all using (landlord_id = auth.uid());

drop policy if exists "Tenants read their landlord rates" on public.utility_rate_configs;
create policy "Tenants read their landlord rates"
  on public.utility_rate_configs for select using (
    exists (select 1 from public.tenants t
      where t.landlord_id = utility_rate_configs.landlord_id
        and t.user_id = auth.uid() and t.is_active = true)
  );

-- ============================================================
-- PAYMENTS POLICIES
-- ============================================================
drop policy if exists "Landlords manage payments" on public.payments;
create policy "Landlords manage payments"
  on public.payments for all using (landlord_id = auth.uid());

drop policy if exists "Tenants read own payments" on public.payments;
create policy "Tenants read own payments"
  on public.payments for select using (
    exists (select 1 from public.tenants t
      where t.id = payments.tenant_id and t.user_id = auth.uid())
  );

drop policy if exists "Tenants submit payment" on public.payments;
create policy "Tenants submit payment"
  on public.payments for insert with check (
    exists (select 1 from public.tenants t
      where t.id = payments.tenant_id and t.user_id = auth.uid() and t.is_active = true)
    and status = 'Pending'
  );

-- ============================================================
-- ANNOUNCEMENTS POLICIES
-- ============================================================
drop policy if exists "Landlords manage announcements" on public.announcements;
create policy "Landlords manage announcements"
  on public.announcements for all using (landlord_id = auth.uid());

drop policy if exists "Tenants read active announcements" on public.announcements;
create policy "Tenants read active announcements"
  on public.announcements for select using (
    is_active = true
    and (expiry_date is null or expiry_date >= current_date)
    and exists (select 1 from public.tenants t
      where t.landlord_id = announcements.landlord_id
        and t.user_id = auth.uid() and t.is_active = true)
  );

-- ============================================================
-- MAINTENANCE REQUESTS POLICIES
-- ============================================================
drop policy if exists "Tenants manage own requests" on public.maintenance_requests;
create policy "Tenants manage own requests"
  on public.maintenance_requests for all using (
    exists (select 1 from public.tenants t
      where t.id = maintenance_requests.tenant_id and t.user_id = auth.uid())
  );

drop policy if exists "Landlords manage requests" on public.maintenance_requests;
create policy "Landlords manage requests"
  on public.maintenance_requests for all using (landlord_id = auth.uid());

-- ============================================================
-- ANNOUNCEMENT READS POLICIES
-- ============================================================
drop policy if exists "Users manage own reads" on public.announcement_reads;
create policy "Users manage own reads"
  on public.announcement_reads for all using (user_id = auth.uid());

-- ============================================================
-- STORAGE POLICIES
-- ============================================================
drop policy if exists "Tenants upload meter photos" on storage.objects;
create policy "Tenants upload meter photos"
  on storage.objects for insert
  with check (
    bucket_id = 'meter-photos'
    and auth.uid()::text = (storage.foldername(name))[1]
  );

drop policy if exists "Landlord reads meter photos" on storage.objects;
create policy "Landlord reads meter photos"
  on storage.objects for select
  using (
    bucket_id = 'meter-photos'
    and exists (
      select 1 from public.profiles p where p.id = auth.uid() and p.role = 'landlord'
    )
  );

drop policy if exists "Tenant reads own meter photos" on storage.objects;
create policy "Tenant reads own meter photos"
  on storage.objects for select
  using (
    bucket_id = 'meter-photos'
    and auth.uid()::text = (storage.foldername(name))[1]
  );