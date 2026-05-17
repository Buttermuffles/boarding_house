-- ============================================================
-- Migration 13: Repair Supabase Auth Seed Data
-- ============================================================
-- Ensures seeded email users have confirmed auth state, matching identities,
-- and normalized auth metadata for login.

create extension if not exists pgcrypto;
create extension if not exists "uuid-ossp";

do $$
declare
  rec record;
  user_role text;
  user_full_name text;
begin
  for rec in
    select id, lower(email) as email
    from auth.users
    where lower(email) in (
      'admin@boardinghouse.local',
      'superadmin@boardinghouse.local',
      'landlord.main@boardinghouse.local',
      'landlord@boardinghouse.local',
      'tenant.main@boardinghouse.local',
      'tenant@boardinghouse.local'
    )
  loop
    case rec.email
      when 'admin@boardinghouse.local' then
        user_role := 'superadmin';
        user_full_name := 'System Administrator';
      when 'superadmin@boardinghouse.local' then
        user_role := 'superadmin';
        user_full_name := 'System Superadmin';
      when 'landlord.main@boardinghouse.local' then
        user_role := 'landlord';
        user_full_name := 'Primary Landlord';
      when 'landlord@boardinghouse.local' then
        user_role := 'landlord';
        user_full_name := 'Demo Landlord';
      when 'tenant.main@boardinghouse.local' then
        user_role := 'tenant';
        user_full_name := 'Primary Tenant';
      when 'tenant@boardinghouse.local' then
        user_role := 'tenant';
        user_full_name := 'Demo Tenant';
      else
        user_role := 'tenant';
        user_full_name := 'Demo User';
    end case;

    update auth.users
    set
      email_confirmed_at = coalesce(email_confirmed_at, now()),
      raw_app_meta_data = coalesce(raw_app_meta_data, '{"provider":"email","providers":["email"]}'::jsonb),
      raw_user_meta_data = jsonb_strip_nulls(
        coalesce(raw_user_meta_data, '{}'::jsonb) || jsonb_build_object(
          'role', user_role,
          'full_name', user_full_name,
          'is_active', true
        )
      ),
      updated_at = now()
    where id = rec.id;

    if not exists (
      select 1 from auth.identities i
      where i.user_id = rec.id
        and i.provider = 'email'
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
        rec.id,
        json_build_object(
          'email', rec.email,
          'sub', rec.id::text
        )::jsonb,
        'email',
        rec.email,
        now(),
        now()
      );
    end if;
  end loop;
end
$$ language plpgsql;
