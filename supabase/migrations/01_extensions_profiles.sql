-- ============================================================
-- Migration 01: Extensions & Profiles
-- Run in Supabase SQL Editor
-- ============================================================

create extension if not exists "uuid-ossp";

create table if not exists public.profiles (
  id           uuid references auth.users(id) on delete cascade primary key,
  role         text not null check (role in ('superadmin', 'landlord', 'tenant')),
  full_name    text not null,
  phone        text,
  avatar_url   text,
  emergency_contact_name  text,
  emergency_contact_phone text,
  created_at   timestamptz default now(),
  updated_at   timestamptz default now()
);

create or replace function public.handle_new_user()
returns trigger as $$
begin
  insert into public.profiles (id, role, full_name)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'role', 'tenant'),
    coalesce(new.raw_user_meta_data->>'full_name', '')
  );
  return new;
end;
$$ language plpgsql security definer;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();
