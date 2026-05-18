-- ============================================================
-- Migration 15: Remove all Row Level Security (RLS)
-- ============================================================

-- Disable RLS on app tables
alter table if exists public.profiles                disable row level security;
alter table if exists public.rooms                   disable row level security;
alter table if exists public.tenants                 disable row level security;
alter table if exists public.payments                disable row level security;
alter table if exists public.utility_bills           disable row level security;
alter table if exists public.utility_rate_configs    disable row level security;
alter table if exists public.announcements           disable row level security;
alter table if exists public.maintenance_requests    disable row level security;
alter table if exists public.announcement_reads      disable row level security;
alter table if exists public.landlord_subscriptions  disable row level security;
alter table if exists public.subscription_invoices   disable row level security;
alter table if exists public.subscription_plans      disable row level security;


-- Disable RLS on storage objects if used
-- Note: Supabase storage tables are owned by the system role and may not be alterable from the project SQL editor.
-- If this statement fails due to ownership, remove or skip it and keep the rest of the script.
-- alter table if exists storage.objects disable row level security;

-- Drop app policies

-- profiles
 drop policy if exists "Users read own profile" on public.profiles;
 drop policy if exists "Landlords read tenant profiles" on public.profiles;
 drop policy if exists "Users update own profile" on public.profiles;
 drop policy if exists "Superadmin reads all profiles" on public.profiles;
 drop policy if exists "Superadmin updates profiles" on public.profiles;

-- subscription_plans
 drop policy if exists "Anyone can read plans" on public.subscription_plans;

-- landlord_subscriptions
 drop policy if exists "Landlords read own subscription" on public.landlord_subscriptions;
 drop policy if exists "Service role manages subscriptions" on public.landlord_subscriptions;
 drop policy if exists "Superadmin reads subscriptions" on public.landlord_subscriptions;
 drop policy if exists "Superadmin updates subscriptions" on public.landlord_subscriptions;

-- rooms
 drop policy if exists "Landlords manage own rooms" on public.rooms;
 drop policy if exists "Tenants read assigned room" on public.rooms;

-- tenants
 drop policy if exists "Landlords manage own tenants" on public.tenants;
 drop policy if exists "Tenants read own record" on public.tenants;
 drop policy if exists "Superadmin reads all tenants" on public.tenants;
 drop policy if exists "Superadmin updates all tenants" on public.tenants;

-- utility_bills
 drop policy if exists "Landlords manage utility bills" on public.utility_bills;
 drop policy if exists "Tenants read own utility bills" on public.utility_bills;

-- utility_rate_configs
 drop policy if exists "Landlords manage own rate config" on public.utility_rate_configs;
 drop policy if exists "Tenants read their landlord rates" on public.utility_rate_configs;

-- payments
 drop policy if exists "Landlords manage payments" on public.payments;
 drop policy if exists "Tenants read own payments" on public.payments;
 drop policy if exists "Tenants submit payment" on public.payments;

-- announcements
 drop policy if exists "Landlords manage announcements" on public.announcements;
 drop policy if exists "Tenants read active announcements" on public.announcements;

-- maintenance_requests
 drop policy if exists "Tenants manage own requests" on public.maintenance_requests;
 drop policy if exists "Landlords manage requests" on public.maintenance_requests;

-- announcement_reads
 drop policy if exists "Users manage own reads" on public.announcement_reads;

-- storage policies
 drop policy if exists "Tenants upload meter photos" on storage.objects;
 drop policy if exists "Landlord reads meter photos" on storage.objects;
 drop policy if exists "Tenant reads own meter photos" on storage.objects;


