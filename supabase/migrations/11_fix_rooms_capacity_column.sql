-- Ensure rooms.capacity exists for all deployed databases.
-- This migration is idempotent and safe to run multiple times.

alter table if exists public.rooms
  add column if not exists capacity int;

update public.rooms
set capacity = 1
where capacity is null;

alter table public.rooms
  alter column capacity set default 1;

alter table public.rooms
  alter column capacity set not null;

-- Ask PostgREST to refresh schema cache (no-op if unavailable).
do $$
begin
  perform pg_notify('pgrst', 'reload schema');
exception
  when others then
    null;
end
$$;
