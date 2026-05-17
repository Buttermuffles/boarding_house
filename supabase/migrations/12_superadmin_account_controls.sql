-- ============================================================
-- Migration 12: Superadmin Account Controls
-- ============================================================
-- Adds account activation flag and grants superadmin control over
-- landlord/tenant account state and subscription status.

alter table public.profiles
  add column if not exists is_active boolean not null default true;

update public.profiles
set is_active = true
where is_active is null;

create or replace function public.is_superadmin(uid uuid default auth.uid())
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.profiles p
    where p.id = uid
      and p.role = 'superadmin'
      and p.is_active = true
  );
$$;

drop policy if exists "Superadmin reads all profiles" on public.profiles;
create policy "Superadmin reads all profiles"
  on public.profiles for select
  using (public.is_superadmin());

drop policy if exists "Superadmin updates profiles" on public.profiles;
create policy "Superadmin updates profiles"
  on public.profiles for update
  using (public.is_superadmin())
  with check (public.is_superadmin());

drop policy if exists "Superadmin reads all tenants" on public.tenants;
create policy "Superadmin reads all tenants"
  on public.tenants for select
  using (public.is_superadmin());

drop policy if exists "Superadmin updates all tenants" on public.tenants;
create policy "Superadmin updates all tenants"
  on public.tenants for update
  using (public.is_superadmin())
  with check (public.is_superadmin());

drop policy if exists "Superadmin reads subscriptions" on public.landlord_subscriptions;
create policy "Superadmin reads subscriptions"
  on public.landlord_subscriptions for select
  using (public.is_superadmin());

drop policy if exists "Superadmin updates subscriptions" on public.landlord_subscriptions;
create policy "Superadmin updates subscriptions"
  on public.landlord_subscriptions for update
  using (public.is_superadmin())
  with check (public.is_superadmin());
