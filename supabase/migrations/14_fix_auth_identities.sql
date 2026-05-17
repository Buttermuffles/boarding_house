-- ============================================================
-- Migration 14: Repair Supabase Seed Auth Accounts
-- ============================================================
-- This script fully repairs the seeded auth users, identities, and profiles
-- for the Boarding House demo accounts.
-- It is intended to be run once in the Supabase SQL editor.

create extension if not exists pgcrypto;
create extension if not exists "uuid-ossp";

-- Seed account list:
--   admin@boardinghouse.local  / Admin#12345
--   superadmin@boardinghouse.local / Admin#12345
--   landlord.main@boardinghouse.local / Landlord#12345
--   landlord@boardinghouse.local / Landlord#12345
--   tenant.main@boardinghouse.local / Tenant#12345
--   tenant@boardinghouse.local / Tenant#12345

-- Clear out any broken identity rows for the seeded emails.
delete from auth.identities
where provider = 'email'
  and lower(provider_id) in (
    'admin@boardinghouse.local',
    'superadmin@boardinghouse.local',
    'landlord.main@boardinghouse.local',
    'landlord@boardinghouse.local',
    'tenant.main@boardinghouse.local',
    'tenant@boardinghouse.local'
  );

-- Reinsert or update the seeded auth.users rows with correct metadata.
-- Keep existing user ids if accounts already exist.
do $$
declare
  v_admin_id uuid;
  v_superadmin_id uuid;
  v_landlord_main_id uuid;
  v_landlord_id uuid;
  v_tenant_main_id uuid;
  v_tenant_id uuid;
begin
  select id into v_admin_id
  from auth.users
  where lower(email) = 'admin@boardinghouse.local'
  limit 1;

  select id into v_superadmin_id
  from auth.users
  where lower(email) = 'superadmin@boardinghouse.local'
  limit 1;

  select id into v_landlord_main_id
  from auth.users
  where lower(email) = 'landlord.main@boardinghouse.local'
  limit 1;

  select id into v_landlord_id
  from auth.users
  where lower(email) = 'landlord@boardinghouse.local'
  limit 1;

  select id into v_tenant_main_id
  from auth.users
  where lower(email) = 'tenant.main@boardinghouse.local'
  limit 1;

  select id into v_tenant_id
  from auth.users
  where lower(email) = 'tenant@boardinghouse.local'
  limit 1;

  if v_admin_id is null then
    v_admin_id := uuid_generate_v4();
    insert into auth.users (
      id, instance_id, aud, role, email, encrypted_password,
      email_confirmed_at, raw_user_meta_data, raw_app_meta_data,
      created_at, updated_at, confirmation_token, recovery_token
    ) values (
      v_admin_id,
      '00000000-0000-0000-0000-000000000000',
      'authenticated',
      'authenticated',
      'admin@boardinghouse.local',
      crypt('Admin#12345', gen_salt('bf')),
      now(),
      '{"full_name":"System Administrator","role":"superadmin","is_active":true}'::jsonb,
      '{"provider":"email","providers":["email"]}'::jsonb,
      now(), now(), '', ''
    );
  else
    update auth.users
    set
      encrypted_password = crypt('Admin#12345', gen_salt('bf')),
      email_confirmed_at = coalesce(email_confirmed_at, now()),
      raw_user_meta_data = '{"full_name":"System Administrator","role":"superadmin","is_active":true}'::jsonb,
      raw_app_meta_data = '{"provider":"email","providers":["email"]}'::jsonb,
      confirmation_token = '',
      recovery_token = coalesce(recovery_token, ''),
      updated_at = now()
    where id = v_admin_id;
  end if;

  if v_superadmin_id is null then
    v_superadmin_id := uuid_generate_v4();
    insert into auth.users (
      id, instance_id, aud, role, email, encrypted_password,
      email_confirmed_at, raw_user_meta_data, raw_app_meta_data,
      created_at, updated_at, confirmation_token, recovery_token
    ) values (
      v_superadmin_id,
      '00000000-0000-0000-0000-000000000000',
      'authenticated',
      'authenticated',
      'superadmin@boardinghouse.local',
      crypt('Admin#12345', gen_salt('bf')),
      now(),
      '{"full_name":"System Superadmin","role":"superadmin","is_active":true}'::jsonb,
      '{"provider":"email","providers":["email"]}'::jsonb,
      now(), now(), '', ''
    );
  else
    update auth.users
    set
      encrypted_password = crypt('Admin#12345', gen_salt('bf')),
      email_confirmed_at = coalesce(email_confirmed_at, now()),
      raw_user_meta_data = '{"full_name":"System Superadmin","role":"superadmin","is_active":true}'::jsonb,
      raw_app_meta_data = '{"provider":"email","providers":["email"]}'::jsonb,
      confirmation_token = '',
      recovery_token = coalesce(recovery_token, ''),
      updated_at = now()
    where id = v_superadmin_id;
  end if;

  if v_landlord_main_id is null then
    v_landlord_main_id := uuid_generate_v4();
    insert into auth.users (
      id, instance_id, aud, role, email, encrypted_password,
      email_confirmed_at, raw_user_meta_data, raw_app_meta_data,
      created_at, updated_at, confirmation_token, recovery_token
    ) values (
      v_landlord_main_id,
      '00000000-0000-0000-0000-000000000000',
      'authenticated',
      'authenticated',
      'landlord.main@boardinghouse.local',
      crypt('Landlord#12345', gen_salt('bf')),
      now(),
      '{"full_name":"Primary Landlord","role":"landlord","is_active":true}'::jsonb,
      '{"provider":"email","providers":["email"]}'::jsonb,
      now(), now(), '', ''
    );
  else
    update auth.users
    set
      encrypted_password = crypt('Landlord#12345', gen_salt('bf')),
      email_confirmed_at = coalesce(email_confirmed_at, now()),
      raw_user_meta_data = '{"full_name":"Primary Landlord","role":"landlord","is_active":true}'::jsonb,
      raw_app_meta_data = '{"provider":"email","providers":["email"]}'::jsonb,
      confirmation_token = '',
      recovery_token = coalesce(recovery_token, ''),
      updated_at = now()
    where id = v_landlord_main_id;
  end if;

  if v_landlord_id is null then
    v_landlord_id := uuid_generate_v4();
    insert into auth.users (
      id, instance_id, aud, role, email, encrypted_password,
      email_confirmed_at, raw_user_meta_data, raw_app_meta_data,
      created_at, updated_at, confirmation_token, recovery_token
    ) values (
      v_landlord_id,
      '00000000-0000-0000-0000-000000000000',
      'authenticated',
      'authenticated',
      'landlord@boardinghouse.local',
      crypt('Landlord#12345', gen_salt('bf')),
      now(),
      '{"full_name":"Demo Landlord","role":"landlord","is_active":true}'::jsonb,
      '{"provider":"email","providers":["email"]}'::jsonb,
      now(), now(), '', ''
    );
  else
    update auth.users
    set
      encrypted_password = crypt('Landlord#12345', gen_salt('bf')),
      email_confirmed_at = coalesce(email_confirmed_at, now()),
      raw_user_meta_data = '{"full_name":"Demo Landlord","role":"landlord","is_active":true}'::jsonb,
      raw_app_meta_data = '{"provider":"email","providers":["email"]}'::jsonb,
      confirmation_token = '',
      recovery_token = coalesce(recovery_token, ''),
      updated_at = now()
    where id = v_landlord_id;
  end if;

  if v_tenant_main_id is null then
    v_tenant_main_id := uuid_generate_v4();
    insert into auth.users (
      id, instance_id, aud, role, email, encrypted_password,
      email_confirmed_at, raw_user_meta_data, raw_app_meta_data,
      created_at, updated_at, confirmation_token, recovery_token
    ) values (
      v_tenant_main_id,
      '00000000-0000-0000-0000-000000000000',
      'authenticated',
      'authenticated',
      'tenant.main@boardinghouse.local',
      crypt('Tenant#12345', gen_salt('bf')),
      now(),
      '{"full_name":"Primary Tenant","role":"tenant","is_active":true}'::jsonb,
      '{"provider":"email","providers":["email"]}'::jsonb,
      now(), now(), '', ''
    );
  else
    update auth.users
    set
      encrypted_password = crypt('Tenant#12345', gen_salt('bf')),
      email_confirmed_at = coalesce(email_confirmed_at, now()),
      raw_user_meta_data = '{"full_name":"Primary Tenant","role":"tenant","is_active":true}'::jsonb,
      raw_app_meta_data = '{"provider":"email","providers":["email"]}'::jsonb,
      confirmation_token = '',
      recovery_token = coalesce(recovery_token, ''),
      updated_at = now()
    where id = v_tenant_main_id;
  end if;

  if v_tenant_id is null then
    v_tenant_id := uuid_generate_v4();
    insert into auth.users (
      id, instance_id, aud, role, email, encrypted_password,
      email_confirmed_at, raw_user_meta_data, raw_app_meta_data,
      created_at, updated_at, confirmation_token, recovery_token
    ) values (
      v_tenant_id,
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
  else
    update auth.users
    set
      encrypted_password = crypt('Tenant#12345', gen_salt('bf')),
      email_confirmed_at = coalesce(email_confirmed_at, now()),
      raw_user_meta_data = '{"full_name":"Demo Tenant","role":"tenant","is_active":true}'::jsonb,
      raw_app_meta_data = '{"provider":"email","providers":["email"]}'::jsonb,
      confirmation_token = '',
      recovery_token = coalesce(recovery_token, ''),
      updated_at = now()
    where id = v_tenant_id;
  end if;

  -- Rebuild identities for seeded accounts.
  insert into auth.identities (
    id, user_id, identity_data, provider, provider_id, created_at, updated_at
  ) values (
    uuid_generate_v4(),
    v_admin_id,
    json_build_object('sub', v_admin_id::text, 'email', 'admin@boardinghouse.local')::jsonb,
    'email',
    'admin@boardinghouse.local',
    now(),
    now()
  ) on conflict (provider, provider_id) do update
    set user_id = excluded.user_id,
        identity_data = excluded.identity_data,
        updated_at = now();

  insert into auth.identities (
    id, user_id, identity_data, provider, provider_id, created_at, updated_at
  ) values (
    uuid_generate_v4(),
    v_superadmin_id,
    json_build_object('sub', v_superadmin_id::text, 'email', 'superadmin@boardinghouse.local')::jsonb,
    'email',
    'superadmin@boardinghouse.local',
    now(),
    now()
  ) on conflict (provider, provider_id) do update
    set user_id = excluded.user_id,
        identity_data = excluded.identity_data,
        updated_at = now();

  insert into auth.identities (
    id, user_id, identity_data, provider, provider_id, created_at, updated_at
  ) values (
    uuid_generate_v4(),
    v_landlord_main_id,
    json_build_object('sub', v_landlord_main_id::text, 'email', 'landlord.main@boardinghouse.local')::jsonb,
    'email',
    'landlord.main@boardinghouse.local',
    now(),
    now()
  ) on conflict (provider, provider_id) do update
    set user_id = excluded.user_id,
        identity_data = excluded.identity_data,
        updated_at = now();

  insert into auth.identities (
    id, user_id, identity_data, provider, provider_id, created_at, updated_at
  ) values (
    uuid_generate_v4(),
    v_landlord_id,
    json_build_object('sub', v_landlord_id::text, 'email', 'landlord@boardinghouse.local')::jsonb,
    'email',
    'landlord@boardinghouse.local',
    now(),
    now()
  ) on conflict (provider, provider_id) do update
    set user_id = excluded.user_id,
        identity_data = excluded.identity_data,
        updated_at = now();

  insert into auth.identities (
    id, user_id, identity_data, provider, provider_id, created_at, updated_at
  ) values (
    uuid_generate_v4(),
    v_tenant_main_id,
    json_build_object('sub', v_tenant_main_id::text, 'email', 'tenant.main@boardinghouse.local')::jsonb,
    'email',
    'tenant.main@boardinghouse.local',
    now(),
    now()
  ) on conflict (provider, provider_id) do update
    set user_id = excluded.user_id,
        identity_data = excluded.identity_data,
        updated_at = now();

  insert into auth.identities (
    id, user_id, identity_data, provider, provider_id, created_at, updated_at
  ) values (
    uuid_generate_v4(),
    v_tenant_id,
    json_build_object('sub', v_tenant_id::text, 'email', 'tenant@boardinghouse.local')::jsonb,
    'email',
    'tenant@boardinghouse.local',
    now(),
    now()
  ) on conflict (provider, provider_id) do update
    set user_id = excluded.user_id,
        identity_data = excluded.identity_data,
        updated_at = now();

  -- Ensure all seed accounts have matching protected profile rows.
  insert into public.profiles (id, role, full_name, is_active)
  values
    (v_admin_id, 'superadmin', 'System Administrator', true),
    (v_superadmin_id, 'superadmin', 'System Superadmin', true),
    (v_landlord_main_id, 'landlord', 'Primary Landlord', true),
    (v_landlord_id, 'landlord', 'Demo Landlord', true),
    (v_tenant_main_id, 'tenant', 'Primary Tenant', true),
    (v_tenant_id, 'tenant', 'Demo Tenant', true)
  on conflict (id) do update
    set role = excluded.role,
        full_name = excluded.full_name,
        is_active = excluded.is_active,
        updated_at = now();
end
$$ language plpgsql;

-- Ensure new auth user trigger is safe.
create or replace function public.handle_new_user()
returns trigger as $$
begin
  insert into public.profiles (id, role, full_name, is_active)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'role', 'tenant'),
    coalesce(new.raw_user_meta_data->>'full_name', ''),
    true
  )
  on conflict (id) do nothing;
  return new;
end;
$$ language plpgsql security definer;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

notify pgrst, 'reload schema';

