-- Seed or repair demo accounts used by the login screen.
-- This script is idempotent and also repairs existing malformed auth rows.

create extension if not exists pgcrypto;

DO $$
DECLARE
  superadmin_id uuid;
  landlord_id   uuid;
  tenant_id     uuid;
BEGIN

  -- Superadmin
  SELECT id INTO superadmin_id FROM auth.users WHERE lower(email) = 'superadmin@boardinghouse.local' LIMIT 1;
  IF superadmin_id IS NULL THEN
    superadmin_id := gen_random_uuid();
    INSERT INTO auth.users (
      id, instance_id, email, encrypted_password, email_confirmed_at,
      raw_app_meta_data, raw_user_meta_data, role, aud,
      created_at, updated_at, confirmation_token, recovery_token
    ) VALUES (
      superadmin_id,
      '00000000-0000-0000-0000-000000000000',
      'superadmin@boardinghouse.local',
      crypt('Admin#12345', gen_salt('bf')),
      now(),
      '{"provider":"email","providers":["email"],"role":"superadmin"}',
      '{"full_name":"Super Admin","role":"superadmin","is_active":true}',
      'authenticated', 'authenticated', now(), now(), '', ''
    );
  END IF;

  UPDATE auth.users
    SET encrypted_password = crypt('Admin#12345', gen_salt('bf')),
        email_confirmed_at = coalesce(email_confirmed_at, now()),
        confirmation_token = '',
        recovery_token = coalesce(recovery_token, ''),
        raw_app_meta_data = '{"provider":"email","providers":["email"],"role":"superadmin"}'::jsonb,
        raw_user_meta_data = '{"full_name":"Super Admin","role":"superadmin","is_active":true}'::jsonb,
        role = 'authenticated',
        aud = 'authenticated',
        updated_at = now()
  WHERE id = superadmin_id;

  IF NOT EXISTS (
    SELECT 1
    FROM auth.identities
    WHERE user_id = superadmin_id
      AND provider = 'email'
  ) THEN
    INSERT INTO auth.identities (
      id, user_id, provider_id, provider, identity_data,
      last_sign_in_at, created_at, updated_at
    ) VALUES (
      gen_random_uuid(), superadmin_id,
      'superadmin@boardinghouse.local', 'email',
      jsonb_build_object('sub', superadmin_id::text, 'email', 'superadmin@boardinghouse.local'),
      now(), now(), now()
    );
  END IF;

  INSERT INTO public.profiles (id, full_name, role, is_active, created_at, updated_at)
  VALUES (superadmin_id, 'Super Admin', 'superadmin', true, now(), now())
  ON CONFLICT (id) DO UPDATE SET full_name = 'Super Admin', role = 'superadmin', is_active = true;

  -- Landlord
  SELECT id INTO landlord_id FROM auth.users WHERE lower(email) = 'landlord@boardinghouse.local' LIMIT 1;
  IF landlord_id IS NULL THEN
    landlord_id := gen_random_uuid();
    INSERT INTO auth.users (
      id, instance_id, email, encrypted_password, email_confirmed_at,
      raw_app_meta_data, raw_user_meta_data, role, aud,
      created_at, updated_at, confirmation_token, recovery_token
    ) VALUES (
      landlord_id,
      '00000000-0000-0000-0000-000000000000',
      'landlord@boardinghouse.local',
      crypt('Landlord#12345', gen_salt('bf')),
      now(),
      '{"provider":"email","providers":["email"],"role":"landlord"}',
      '{"full_name":"Demo Landlord","role":"landlord","is_active":true}',
      'authenticated', 'authenticated', now(), now(), '', ''
    );
  END IF;

  UPDATE auth.users
    SET encrypted_password = crypt('Landlord#12345', gen_salt('bf')),
        email_confirmed_at = coalesce(email_confirmed_at, now()),
        confirmation_token = '',
        recovery_token = coalesce(recovery_token, ''),
        raw_app_meta_data = '{"provider":"email","providers":["email"],"role":"landlord"}'::jsonb,
        raw_user_meta_data = '{"full_name":"Demo Landlord","role":"landlord","is_active":true}'::jsonb,
        role = 'authenticated',
        aud = 'authenticated',
        updated_at = now()
  WHERE id = landlord_id;

  IF NOT EXISTS (
    SELECT 1
    FROM auth.identities
    WHERE user_id = landlord_id
      AND provider = 'email'
  ) THEN
    INSERT INTO auth.identities (
      id, user_id, provider_id, provider, identity_data,
      last_sign_in_at, created_at, updated_at
    ) VALUES (
      gen_random_uuid(), landlord_id,
      'landlord@boardinghouse.local', 'email',
      jsonb_build_object('sub', landlord_id::text, 'email', 'landlord@boardinghouse.local'),
      now(), now(), now()
    );
  END IF;

  INSERT INTO public.profiles (id, full_name, role, is_active, created_at, updated_at)
  VALUES (landlord_id, 'Demo Landlord', 'landlord', true, now(), now())
  ON CONFLICT (id) DO UPDATE SET full_name = 'Demo Landlord', role = 'landlord', is_active = true;

  -- Tenant
  SELECT id INTO tenant_id FROM auth.users WHERE lower(email) = 'tenant@boardinghouse.local' LIMIT 1;
  IF tenant_id IS NULL THEN
    tenant_id := gen_random_uuid();
    INSERT INTO auth.users (
      id, instance_id, email, encrypted_password, email_confirmed_at,
      raw_app_meta_data, raw_user_meta_data, role, aud,
      created_at, updated_at, confirmation_token, recovery_token
    ) VALUES (
      tenant_id,
      '00000000-0000-0000-0000-000000000000',
      'tenant@boardinghouse.local',
      crypt('Tenant#12345', gen_salt('bf')),
      now(),
      '{"provider":"email","providers":["email"],"role":"tenant"}',
      '{"full_name":"Demo Tenant","role":"tenant","is_active":true}',
      'authenticated', 'authenticated', now(), now(), '', ''
    );
  END IF;

  UPDATE auth.users
    SET encrypted_password = crypt('Tenant#12345', gen_salt('bf')),
        email_confirmed_at = coalesce(email_confirmed_at, now()),
        confirmation_token = '',
        recovery_token = coalesce(recovery_token, ''),
        raw_app_meta_data = '{"provider":"email","providers":["email"],"role":"tenant"}'::jsonb,
        raw_user_meta_data = '{"full_name":"Demo Tenant","role":"tenant","is_active":true}'::jsonb,
        role = 'authenticated',
        aud = 'authenticated',
        updated_at = now()
  WHERE id = tenant_id;

  IF NOT EXISTS (
    SELECT 1
    FROM auth.identities
    WHERE user_id = tenant_id
      AND provider = 'email'
  ) THEN
    INSERT INTO auth.identities (
      id, user_id, provider_id, provider, identity_data,
      last_sign_in_at, created_at, updated_at
    ) VALUES (
      gen_random_uuid(), tenant_id,
      'tenant@boardinghouse.local', 'email',
      jsonb_build_object('sub', tenant_id::text, 'email', 'tenant@boardinghouse.local'),
      now(), now(), now()
    );
  END IF;

  INSERT INTO public.profiles (id, full_name, role, is_active, created_at, updated_at)
  VALUES (tenant_id, 'Demo Tenant', 'tenant', true, now(), now())
  ON CONFLICT (id) DO UPDATE SET full_name = 'Demo Tenant', role = 'tenant', is_active = true;

END $$;
