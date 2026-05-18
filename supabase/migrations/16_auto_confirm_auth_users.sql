-- ============================================================
-- Migration 16: Auto-confirm Supabase Auth Users
-- ============================================================

-- This script marks existing auth users as confirmed so they do not need email verification.
-- It also clears pending confirmation tokens.

update auth.users
set
  email_confirmed_at = coalesce(email_confirmed_at, now()),
  confirmation_token = '',
  recovery_token = coalesce(recovery_token, '')
where email is not null;

-- If you want to auto-confirm only seeded demo users, use this instead:
--
-- update auth.users
-- set
--   email_confirmed_at = coalesce(email_confirmed_at, now()),
--   confirmation_token = '',
--   recovery_token = coalesce(recovery_token, '')
-- where lower(email) in (
--   'superadmin@boardinghouse.local',
--   'landlord@boardinghouse.local',
--   'tenant@boardinghouse.local'
-- );

-- NOTE: This only affects existing users.
-- For new signups, disable email confirmations in the Supabase Auth settings
-- under Authentication -> Settings -> Email confirmations.
