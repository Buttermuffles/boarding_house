-- ============================================================
-- Migration 03: Rooms & Tenants
-- ============================================================

create table if not exists public.rooms (
  id           uuid default uuid_generate_v4() primary key,
  landlord_id  uuid references public.profiles(id) on delete cascade not null,
  room_number  text not null,
  room_type    text not null check (room_type in ('Single', 'Double', 'Suite', 'Studio')),
  floor        int not null default 1,
  status       text not null default 'Available'
               check (status in ('Available', 'Occupied', 'Maintenance', 'Reserved')),
  monthly_rate numeric(10,2) not null,
  capacity     int not null default 1,
  description  text,
  amenities    text[] default '{}',
  photo_urls   text[] default '{}',
  electric_meter_initial numeric(10,2) default 0,
  water_meter_initial    numeric(10,2) default 0,
  created_at   timestamptz default now(),
  updated_at   timestamptz default now(),
  unique (landlord_id, room_number)
);

create table if not exists public.tenants (
  id               uuid default uuid_generate_v4() primary key,
  user_id          uuid references public.profiles(id) on delete set null,
  landlord_id      uuid references public.profiles(id) on delete cascade not null,
  room_id          uuid references public.rooms(id) on delete set null,
  move_in_date     date not null,
  move_out_date    date,
  deposit_paid     numeric(10,2) default 0,
  deposit_returned numeric(10,2) default 0,
  is_active        boolean default true,
  notes            text,
  created_at       timestamptz default now(),
  updated_at       timestamptz default now()
);
