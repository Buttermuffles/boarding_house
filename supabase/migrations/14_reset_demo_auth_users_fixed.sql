-- Reset demo auth users and related auth state with correct text/uuid casting.
-- Run this in Supabase SQL editor for project csrindasxrgiodwtbrqo.

create extension if not exists pgcrypto;

do $$
declare
  u_super uuid;
  u_land uuid;
  u_tenant uuid;
begin
  delete from auth.refresh_tokens
  where user_id in (
    select id::text from auth.users
    where lower(email) in (
      'superadmin@boardinghouse.local',
      'landlord@boardinghouse.local',
      'tenant@boardinghouse.local'
    )
  );

  delete from auth.sessions
  where user_id in (
    select id from auth.users
    where lower(email) in (
      'superadmin@boardinghouse.local',
      'landlord@boardinghouse.local',
      'tenant@boardinghouse.local'
    )
  );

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
    'superadmin@boardinghouse.local',
    'landlord@boardinghouse.local',
    'tenant@boardinghouse.local'
  );

  u_super := gen_random_uuid();
  u_land := gen_random_uuid();
  u_tenant := gen_random_uuid();

  insert into auth.users (
    id, instance_id, aud, role, email, encrypted_password, email_confirmed_at,
    raw_user_meta_data, raw_app_meta_data, created_at, updated_at, confirmation_token, recovery_token
  ) values
  (
    u_super,
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'superadmin@boardinghouse.local',
    crypt('Admin#12345', gen_salt('bf')),
    now(),
    '{"full_name":"Super Admin","role":"superadmin","is_active":true}'::jsonb,
    '{"provider":"email","providers":["email"]}'::jsonb,
    now(), now(), '', ''
  ),
  (
    u_land,
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'landlord@boardinghouse.local',
    crypt('Landlord#12345', gen_salt('bf')),
    now(),
    '{"full_name":"Demo Landlord","role":"landlord","is_active":true}'::jsonb,
    '{"provider":"email","providers":["email"]}'::jsonb,
    now(), now(), '', ''
  ),
  (
    u_tenant,
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'tenant@boardinghouse.local',
    crypt('Tenant#12345', gen_salt('bf')),
    now(),
    '{"full_name":"Demo Tenant","role":"tenant","is_active":true}'::jsonb,
    '{"provider":"email","providers":["email"]}'::jsonb,
    now(), now(), '', ''
  );

  insert into auth.identities (
    id, user_id, identity_data, provider, provider_id, created_at, updated_at
  ) values
  (gen_random_uuid(), u_super, jsonb_build_object('sub', u_super::text, 'email', 'superadmin@boardinghouse.local'), 'email', 'superadmin@boardinghouse.local', now(), now()),
  (gen_random_uuid(), u_land, jsonb_build_object('sub', u_land::text, 'email', 'landlord@boardinghouse.local'), 'email', 'landlord@boardinghouse.local', now(), now()),
  (gen_random_uuid(), u_tenant, jsonb_build_object('sub', u_tenant::text, 'email', 'tenant@boardinghouse.local'), 'email', 'tenant@boardinghouse.local', now(), now());

  insert into public.profiles (id, role, full_name, is_active, created_at, updated_at)
  values
  (u_super, 'superadmin', 'Super Admin', true, now(), now()),
  (u_land, 'landlord', 'Demo Landlord', true, now(), now()),
  (u_tenant, 'tenant', 'Demo Tenant', true, now(), now())
  on conflict (id) do update
    set role = excluded.role,
        full_name = excluded.full_name,
        is_active = excluded.is_active,
        updated_at = now();
end $$;
