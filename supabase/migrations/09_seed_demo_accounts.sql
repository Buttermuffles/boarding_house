-- ============================================================
-- Migration 09: Seed Demo Accounts (Superadmin/Landlord/Tenant)
-- ============================================================
-- Idempotent — safe to run multiple times.
-- Uses direct INSERT INTO auth.users with crypt() for password hashing.
-- Requires pgcrypto (enabled by default on Supabase).
--
-- Demo credentials:
--   superadmin@boardinghouse.local / Admin#12345
--   landlord@boardinghouse.local   / Landlord#12345
--   tenant@boardinghouse.local     / Tenant#12345

create extension if not exists pgcrypto;

-- Ensure profiles constraint allows superadmin
alter table public.profiles
  drop constraint if exists profiles_role_check;

alter table public.profiles
  add constraint profiles_role_check
  check (role in ('superadmin', 'landlord', 'tenant'));

do $$
declare
  v_superadmin_id uuid;
  v_landlord_id   uuid;
  v_tenant_id     uuid;
  v_room_id       uuid;
begin

  -- ──────────────────────────────────────────────
  -- 1. Superadmin
  -- ──────────────────────────────────────────────
  select id into v_superadmin_id
  from auth.users
  where lower(email) = 'superadmin@boardinghouse.local'
  limit 1;

  if v_superadmin_id is null then
    v_superadmin_id := uuid_generate_v4();

    insert into auth.users (
      id,
      instance_id,
      aud,
      role,
      email,
      encrypted_password,
      email_confirmed_at,
      raw_user_meta_data,
      raw_app_meta_data,
      created_at,
      updated_at,
      confirmation_token,
      recovery_token
    ) values (
      v_superadmin_id,
      '00000000-0000-0000-0000-000000000000',
      'authenticated',
      'authenticated',
      'superadmin@boardinghouse.local',
      crypt('Admin#12345', gen_salt('bf')),
      now(),
      '{"full_name":"System Superadmin","role":"superadmin"}'::jsonb,
      '{"provider":"email","providers":["email"]}'::jsonb,
      now(),
      now(),
      '',
      ''
    );
  end if;

  update auth.users
    set email_confirmed_at = coalesce(email_confirmed_at, now()),
        confirmation_token = '',
        recovery_token = coalesce(recovery_token, ''),
        raw_user_meta_data = '{"full_name":"System Superadmin","role":"superadmin"}'::jsonb,
        raw_app_meta_data = '{"provider":"email","providers":["email"]}'::jsonb,
        role = 'authenticated',
        updated_at = now()
  where id = v_superadmin_id;

  if not exists (
    select 1 from auth.identities
    where user_id = v_superadmin_id
      and provider = 'email'
  ) then
    insert into auth.identities (
      id,
      user_id,
      identity_data,
      provider,
      provider_id,
      created_at,
      updated_at
    ) values (
      uuid_generate_v4(),
      v_superadmin_id,
      json_build_object(
        'email', 'superadmin@boardinghouse.local',
        'sub', v_superadmin_id::text
      )::jsonb,
      'email',
      'superadmin@boardinghouse.local',
      now(),
      now()
    );
  end if;

  -- Ensure profile row is correct (trigger may have already inserted it)
  insert into public.profiles (id, role, full_name)
  values (v_superadmin_id, 'superadmin', 'System Superadmin')
  on conflict (id) do update
    set role = 'superadmin',
        full_name = 'System Superadmin',
        updated_at = now();

  -- ──────────────────────────────────────────────
  -- 2. Landlord
  -- ──────────────────────────────────────────────
  select id into v_landlord_id
  from auth.users
  where lower(email) = 'landlord@boardinghouse.local'
  limit 1;

  if v_landlord_id is null then
    v_landlord_id := uuid_generate_v4();

    insert into auth.users (
      id,
      instance_id,
      aud,
      role,
      email,
      encrypted_password,
      email_confirmed_at,
      raw_user_meta_data,
      raw_app_meta_data,
      created_at,
      updated_at,
      confirmation_token,
      recovery_token
    ) values (
      v_landlord_id,
      '00000000-0000-0000-0000-000000000000',
      'authenticated',
      'authenticated',
      'landlord@boardinghouse.local',
      crypt('Landlord#12345', gen_salt('bf')),
      now(),
      '{"full_name":"Demo Landlord","role":"landlord"}'::jsonb,
      '{"provider":"email","providers":["email"]}'::jsonb,
      now(),
      now(),
      '',
      ''
    );
  end if;

  update auth.users
    set email_confirmed_at = coalesce(email_confirmed_at, now()),
        confirmation_token = '',
        recovery_token = coalesce(recovery_token, ''),
        raw_user_meta_data = '{"full_name":"Demo Landlord","role":"landlord"}'::jsonb,
        raw_app_meta_data = '{"provider":"email","providers":["email"]}'::jsonb,
        role = 'authenticated',
        updated_at = now()
  where id = v_landlord_id;

  if not exists (
    select 1 from auth.identities
    where user_id = v_landlord_id
      and provider = 'email'
  ) then
    insert into auth.identities (
      id,
      user_id,
      identity_data,
      provider,
      provider_id,
      created_at,
      updated_at
    ) values (
      uuid_generate_v4(),
      v_landlord_id,
      json_build_object(
        'email', 'landlord@boardinghouse.local',
        'sub', v_landlord_id::text
      )::jsonb,
      'email',
      'landlord@boardinghouse.local',
      now(),
      now()
    );
  end if;

  insert into public.profiles (id, role, full_name)
  values (v_landlord_id, 'landlord', 'Demo Landlord')
  on conflict (id) do update
    set role = 'landlord',
        full_name = 'Demo Landlord',
        updated_at = now();

  -- ──────────────────────────────────────────────
  -- 3. Demo room for landlord
  -- ──────────────────────────────────────────────
  insert into public.rooms (
    landlord_id,
    room_number,
    room_type,
    floor,
    status,
    monthly_rate,
    description
  ) values (
    v_landlord_id,
    'A-101',
    'Single',
    1,
    'Occupied',
    4500,
    'Seeded demo room'
  )
  on conflict (landlord_id, room_number) do update
    set status       = excluded.status,
        monthly_rate = excluded.monthly_rate,
        updated_at   = now()
  returning id into v_room_id;

  -- ──────────────────────────────────────────────
  -- 4. Tenant
  -- ──────────────────────────────────────────────
  select id into v_tenant_id
  from auth.users
  where lower(email) = 'tenant@boardinghouse.local'
  limit 1;

  if v_tenant_id is null then
    v_tenant_id := uuid_generate_v4();

    insert into auth.users (
      id,
      instance_id,
      aud,
      role,
      email,
      encrypted_password,
      email_confirmed_at,
      raw_user_meta_data,
      raw_app_meta_data,
      created_at,
      updated_at,
      confirmation_token,
      recovery_token
    ) values (
      v_tenant_id,
      '00000000-0000-0000-0000-000000000000',
      'authenticated',
      'authenticated',
      'tenant@boardinghouse.local',
      crypt('Tenant#12345', gen_salt('bf')),
      now(),
      '{"full_name":"Demo Tenant","role":"tenant"}'::jsonb,
      '{"provider":"email","providers":["email"]}'::jsonb,
      now(),
      now(),
      '',
      ''
    );
  end if;

  if not exists (
    select 1 from auth.identities
    where user_id = v_tenant_id
      and provider = 'email'
  ) then
    insert into auth.identities (
      id,
      user_id,
      identity_data,
      provider,
      provider_id,
      created_at,
      updated_at
    ) values (
      uuid_generate_v4(),
      v_tenant_id,
      json_build_object(
        'email', 'tenant@boardinghouse.local',
        'sub', v_tenant_id::text
      )::jsonb,
      'email',
      'tenant@boardinghouse.local',
      now(),
      now()
    );
  end if;

  update auth.users
    set email_confirmed_at = coalesce(email_confirmed_at, now()),
        confirmation_token = '',
        recovery_token = coalesce(recovery_token, ''),
        raw_user_meta_data = '{"full_name":"Demo Tenant","role":"tenant"}'::jsonb,
        raw_app_meta_data = '{"provider":"email","providers":["email"]}'::jsonb,
        role = 'authenticated',
        updated_at = now()
  where id = v_tenant_id;

  if not exists (
    select 1 from auth.identities
    where user_id = v_tenant_id
      and provider = 'email'
  ) then
    insert into auth.identities (
      id,
      user_id,
      identity_data,
      provider,
      provider_id,
      created_at,
      updated_at
    ) values (
      uuid_generate_v4(),
      v_tenant_id,
      json_build_object(
        'email', 'tenant@boardinghouse.local',
        'sub', v_tenant_id::text
      )::jsonb,
      'email',
      'tenant@boardinghouse.local',
      now(),
      now()
    );
  end if;

  insert into public.profiles (id, role, full_name)
  values (v_tenant_id, 'tenant', 'Demo Tenant')
  on conflict (id) do update
    set role = 'tenant',
        full_name = 'Demo Tenant',
        updated_at = now();

  -- ──────────────────────────────────────────────
  -- 5. Tenant record linking tenant user → room
  -- ──────────────────────────────────────────────
  if not exists (
    select 1 from public.tenants
    where user_id = v_tenant_id
      and landlord_id = v_landlord_id
      and room_id = v_room_id
  ) then
    insert into public.tenants (
      user_id,
      landlord_id,
      room_id,
      move_in_date,
      deposit_paid,
      deposit_returned,
      is_active,
      notes
    ) values (
      v_tenant_id,
      v_landlord_id,
      v_room_id,
      current_date,
      4500,
      0,
      true,
      'Seeded demo tenant account'
    );
  end if;

end
$$ language plpgsql;
