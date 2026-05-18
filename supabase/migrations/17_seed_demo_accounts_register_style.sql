-- ============================================================
-- Migration 17: Seed Demo Accounts Using Register-style Auth/Profile Data
-- ============================================================

-- This script seeds demo accounts with the same auth metadata shape used by the
-- app's registration flow, without extra profile fields like is_active.

create extension if not exists pgcrypto;
create extension if not exists "uuid-ossp";

do $$
declare
  u_super uuid;
  u_land uuid;
  u_tenant uuid;
begin
  delete from auth.identities
  where user_id in (
    select id from auth.users
    where lower(email) in (
      'superadmin@boardinghouse.local',
      'landlord@boardinghouse.local',
      'tenant@boardinghouse.local'
    )
  );

  delete from public.profiles
  where id in (
    select id from auth.users
    where lower(email) in (
      'superadmin@boardinghouse.local',
      'landlord@boardinghouse.local',
      'tenant@boardinghouse.local'
    )
  );

  delete from auth.users
  where lower(email) in (
    'superadmin@boardinghouse.com',
    'landlord@boardinghouse.com',
    'tenant@boardinghouse.com'
  );

  u_super := uuid_generate_v4();
  u_land := uuid_generate_v4();
  u_tenant := uuid_generate_v4();

  insert into auth.users (
    id, instance_id, aud, role, email, encrypted_password,
    email_confirmed_at, raw_user_meta_data, raw_app_meta_data,
    created_at, updated_at, confirmation_token, recovery_token
  ) values
  (
    u_super,
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'superadmin@boardinghouse.com',
    crypt('Admin#12345', gen_salt('bf')),
    now(),
    '{"full_name":"System Superadmin","role":"superadmin"}'::jsonb,
    '{"provider":"email","providers":["email"]}'::jsonb,
    now(), now(), '', ''
  ),
  (
    u_land,
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'landlord@boardinghouse.com',
    crypt('Landlord#12345', gen_salt('bf')),
    now(),
    '{"full_name":"Demo Landlord","role":"landlord"}'::jsonb,
    '{"provider":"email","providers":["email"]}'::jsonb,
    now(), now(), '', ''
  ),
  (
    u_tenant,
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'tenant@boardinghouse.com',
    crypt('Tenant#12345', gen_salt('bf')),
    now(),
    '{"full_name":"Demo Tenant","role":"tenant"}'::jsonb,
    '{"provider":"email","providers":["email"]}'::jsonb,
    now(), now(), '', ''
  );

  insert into auth.identities (
    id, user_id, identity_data, provider, provider_id, created_at, updated_at
  ) values
  (
    uuid_generate_v4(),
    u_super,
    jsonb_build_object('sub', u_super::text, 'email', 'superadmin@boardinghouse.com'),
    'email',
    'superadmin@boardinghouse.com',
    now(), now()
  ),
  (
    uuid_generate_v4(),
    u_land,
    jsonb_build_object('sub', u_land::text, 'email', 'landlord@boardinghouse.com'),
    'email',
    'landlord@boardinghouse.com',
    now(), now()
  ),
  (
    uuid_generate_v4(),
    u_tenant,
    jsonb_build_object('sub', u_tenant::text, 'email', 'tenant@boardinghouse.com'),
    'email',
    'tenant@boardinghouse.com',
    now(), now()
  );

  insert into public.profiles (id, role, full_name, created_at, updated_at)
  values
  (u_super, 'superadmin', 'System Superadmin', now(), now()),
  (u_land, 'landlord', 'Demo Landlord', now(), now()),
  (u_tenant, 'tenant', 'Demo Tenant', now(), now())
  on conflict (id) do update
    set role = excluded.role,
        full_name = excluded.full_name,
        updated_at = now();
end $$;
