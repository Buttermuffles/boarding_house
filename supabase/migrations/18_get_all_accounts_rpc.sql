-- RPC: get_all_accounts
-- Called by superadmin to list all registered accounts with subscription and room data
create or replace function public.get_all_accounts()
returns table (
  id uuid,
  email text,
  role text,
  full_name text,
  phone text,
  avatar_url text,
  created_at timestamptz,
  subscription_plan text,
  room_number text
)
language plpgsql
security definer
as $$
begin
  return query
  select
    p.id,
    u.email,
    p.role,
    p.full_name,
    p.phone,
    p.avatar_url,
    p.created_at,
    sp.name as subscription_plan,
    r.room_number
  from public.profiles p
  join auth.users u on u.id = p.id
  left join public.landlord_subscriptions ls on ls.landlord_id = p.id
  left join public.subscription_plans sp on sp.id = ls.plan_id
  left join public.tenants t on t.user_id = p.id and t.is_active = true
  left join public.rooms r on r.id = t.room_id
  order by p.created_at desc;
end;
$$;

grant execute on function public.get_all_accounts() to authenticated;
