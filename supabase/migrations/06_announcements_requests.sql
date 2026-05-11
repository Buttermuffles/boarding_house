-- ============================================================
-- Migration 06: Announcements, Maintenance Requests
-- ============================================================

create table public.announcements (
  id           uuid default uuid_generate_v4() primary key,
  landlord_id  uuid references public.profiles(id) on delete cascade not null,
  title        text not null,
  body         text not null,
  priority     text not null default 'Normal'
               check (priority in ('Normal', 'Urgent', 'Emergency')),
  is_active    boolean default true,
  expiry_date  date,
  created_at   timestamptz default now()
);

create table public.maintenance_requests (
  id           uuid default uuid_generate_v4() primary key,
  tenant_id    uuid references public.tenants(id) on delete cascade not null,
  landlord_id  uuid references public.profiles(id) on delete cascade not null,
  room_id      uuid references public.rooms(id) on delete set null,
  category     text not null
               check (category in ('Plumbing','Electrical','Cleaning','Furniture','Pest Control','Other')),
  title        text not null,
  description  text not null,
  urgency      text not null default 'Normal'
               check (urgency in ('Low','Normal','High','Emergency')),
  status       text not null default 'Pending'
               check (status in ('Pending','In Progress','Resolved','Cancelled')),
  remarks      text,
  photo_urls   text[] default '{}',
  resolved_at  timestamptz,
  created_at   timestamptz default now(),
  updated_at   timestamptz default now()
);

create table public.announcement_reads (
  announcement_id uuid references public.announcements(id) on delete cascade,
  user_id         uuid references public.profiles(id) on delete cascade,
  read_at         timestamptz default now(),
  primary key (announcement_id, user_id)
);
