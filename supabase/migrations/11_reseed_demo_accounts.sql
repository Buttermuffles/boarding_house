-- ============================================================
-- Migration 11: Bootstrap System Accounts
-- ============================================================
-- Creates baseline production accounts with confirmed emails and
-- matching identities/profiles for system initialization.

create extension if not exists pgcrypto;
create extension if not exists "uuid-ossp";

do $$
declare
  v_superadmin_id uuid := uuid_generate_v4();
  v_landlord_id uuid := uuid_generate_v4();
  v_tenant_id uuid := uuid_generate_v4();
  v_room_id uuid;
begin
  delete from auth.identities
  where lower(provider_id) in (
    'admin@boardinghouse.local',
    'superadmin@boardinghouse.local',
    'landlord.main@boardinghouse.local',
    'landlord@boardinghouse.local',
    'tenant.main@boardinghouse.local',
    'tenant@boardinghouse.local'
  );

  delete from auth.users
  where lower(email) in (
    'admin@boardinghouse.local',
    'superadmin@boardinghouse.local',
    'landlord.main@boardinghouse.local',
    'landlord@boardinghouse.local',
    'tenant.main@boardinghouse.local',
    'tenant@boardinghouse.local'
  );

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
    'admin@boardinghouse.local',
    crypt('Admin#12345', gen_salt('bf')),
    now(),
    '{"full_name":"System Administrator","role":"superadmin","is_active":true}'::jsonb,
    '{"provider":"email","providers":["email"]}'::jsonb,
    now(),
    now(),
    '',
    ''
  );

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
    uuid_generate_v4(),
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'superadmin@boardinghouse.local',
    crypt('Admin#12345', gen_salt('bf')),
    now(),
    '{"full_name":"System Superadmin","role":"superadmin","is_active":true}'::jsonb,
    '{"provider":"email","providers":["email"]}'::jsonb,
    now(),
    now(),
    '',
    ''
  );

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
    'landlord.main@boardinghouse.local',
    crypt('Landlord#12345', gen_salt('bf')),
    now(),
    '{"full_name":"Primary Landlord","role":"landlord","is_active":true}'::jsonb,
    '{"provider":"email","providers":["email"]}'::jsonb,
    now(),
    now(),
    '',
    ''
  );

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
    uuid_generate_v4(),
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'landlord@boardinghouse.local',
    crypt('Landlord#12345', gen_salt('bf')),
    now(),
    '{"full_name":"Demo Landlord","role":"landlord","is_active":true}'::jsonb,
    '{"provider":"email","providers":["email"]}'::jsonb,
    now(),
    now(),
    '',
    ''
  );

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
    'tenant.main@boardinghouse.local',
    crypt('Tenant#12345', gen_salt('bf')),
    now(),
    '{"full_name":"Primary Tenant","role":"tenant","is_active":true}'::jsonb,
    '{"provider":"email","providers":["email"]}'::jsonb,
    now(),
    now(),
    '',
    ''
  );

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
    uuid_generate_v4(),
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'tenant@boardinghouse.local',
    crypt('Tenant#12345', gen_salt('bf')),
    now(),
    '{"full_name":"Demo Tenant","role":"tenant","is_active":true}'::jsonb,
    '{"provider":"email","providers":["email"]}'::jsonb,
    now(),
    now(),
    '',
    ''
  );

  insert into auth.identities (
    id,
    user_id,
    identity_data,
    provider,
    provider_id,
    created_at,
    updated_at
  )
  select
    uuid_generate_v4(),
    u.id,
    json_build_object(
      'email', u.email,
      'sub', u.id::text
    )::jsonb,
    'email',
    u.email,
    now(),
    now()
  from auth.users u
  where lower(u.email) in (
    'admin@boardinghouse.local',
    'superadmin@boardinghouse.local',
    'landlord.main@boardinghouse.local',
    'landlord@boardinghouse.local',
    'tenant.main@boardinghouse.local',
    'tenant@boardinghouse.local'
  )
  and not exists (
    select 1 from auth.identities i
    where i.user_id = u.id
      and i.provider = 'email'
  );

  insert into public.profiles (id, role, full_name)
  values
    (v_superadmin_id, 'superadmin', 'System Administrator'),
    (v_landlord_id, 'landlord', 'Primary Landlord'),
    (v_tenant_id, 'tenant', 'Primary Tenant')
  on conflict (id) do update
    set role = excluded.role,
        full_name = excluded.full_name,
        updated_at = now();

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
    'System bootstrap room'
  ) on conflict (landlord_id, room_number) do update
    set status = excluded.status,
        monthly_rate = excluded.monthly_rate,
        updated_at = now()
  returning id into v_room_id;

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
      'System bootstrap tenant account'
    );
  end if;
end
$$ language plpgsql;
