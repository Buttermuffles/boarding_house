-- ============================================================
-- Migration 08: Row Level Security Policies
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

-- profiles
create policy "Users read own profile"
  on public.profiles for select using (auth.uid() = id);

create policy "Landlords read tenant profiles"
  on public.profiles for select using (
    exists (select 1 from public.tenants t where t.user_id = profiles.id and t.landlord_id = auth.uid())
  );

create policy "Users update own profile"
  on public.profiles for update using (auth.uid() = id);

-- subscription_plans (public read)
create policy "Anyone can read plans"
  on public.subscription_plans for select using (true);

-- landlord_subscriptions
create policy "Landlords read own subscription"
  on public.landlord_subscriptions for select using (landlord_id = auth.uid());

create policy "Service role manages subscriptions"
  on public.landlord_subscriptions for all using (auth.role() = 'service_role');

-- rooms
create policy "Landlords manage own rooms"
  on public.rooms for all using (landlord_id = auth.uid());

create policy "Tenants read assigned room"
  on public.rooms for select using (
    exists (select 1 from public.tenants t
      where t.room_id = rooms.id and t.user_id = auth.uid() and t.is_active = true)
  );

-- tenants
create policy "Landlords manage own tenants"
  on public.tenants for all using (landlord_id = auth.uid());

create policy "Tenants read own record"
  on public.tenants for select using (user_id = auth.uid());

-- utility_bills
create policy "Landlords manage utility bills"
  on public.utility_bills for all using (landlord_id = auth.uid());

create policy "Tenants read own utility bills"
  on public.utility_bills for select using (
    exists (select 1 from public.tenants t
      where t.id = utility_bills.tenant_id and t.user_id = auth.uid())
  );

-- utility_rate_configs
create policy "Landlords manage own rate config"
  on public.utility_rate_configs for all using (landlord_id = auth.uid());

create policy "Tenants read their landlord rates"
  on public.utility_rate_configs for select using (
    exists (select 1 from public.tenants t
      where t.landlord_id = utility_rate_configs.landlord_id
        and t.user_id = auth.uid() and t.is_active = true)
  );

-- payments
create policy "Landlords manage payments"
  on public.payments for all using (landlord_id = auth.uid());

create policy "Tenants read own payments"
  on public.payments for select using (
    exists (select 1 from public.tenants t
      where t.id = payments.tenant_id and t.user_id = auth.uid())
  );

create policy "Tenants submit payment"
  on public.payments for insert with check (
    exists (select 1 from public.tenants t
      where t.id = payments.tenant_id and t.user_id = auth.uid() and t.is_active = true)
    and status = 'Pending'
  );

-- announcements
create policy "Landlords manage announcements"
  on public.announcements for all using (landlord_id = auth.uid());

create policy "Tenants read active announcements"
  on public.announcements for select using (
    is_active = true
    and (expiry_date is null or expiry_date >= current_date)
    and exists (select 1 from public.tenants t
      where t.landlord_id = announcements.landlord_id
        and t.user_id = auth.uid() and t.is_active = true)
  );

-- maintenance_requests
create policy "Tenants manage own requests"
  on public.maintenance_requests for all using (
    exists (select 1 from public.tenants t
      where t.id = maintenance_requests.tenant_id and t.user_id = auth.uid())
  );

create policy "Landlords manage requests"
  on public.maintenance_requests for all using (landlord_id = auth.uid());

-- announcement_reads
create policy "Users manage own reads"
  on public.announcement_reads for all using (user_id = auth.uid());

-- ============================================================
-- Storage Bucket Policies (run after creating buckets in dashboard)
-- ============================================================

create policy "Tenants upload meter photos"
  on storage.objects for insert
  with check (
    bucket_id = 'meter-photos'
    and auth.uid()::text = (storage.foldername(name))[1]
  );

create policy "Landlord reads meter photos"
  on storage.objects for select
  using (
    bucket_id = 'meter-photos'
    and exists (
      select 1 from public.profiles p where p.id = auth.uid() and p.role = 'landlord'
    )
  );

create policy "Tenant reads own meter photos"
  on storage.objects for select
  using (
    bucket_id = 'meter-photos'
    and auth.uid()::text = (storage.foldername(name))[1]
  );
