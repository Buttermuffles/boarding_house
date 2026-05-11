-- ============================================================
-- Migration 04: Payments
-- ============================================================

create table public.payments (
  id              uuid default uuid_generate_v4() primary key,
  tenant_id       uuid references public.tenants(id) on delete cascade not null,
  landlord_id     uuid references public.profiles(id) on delete cascade not null,
  payment_type    text not null default 'rent'
                  check (payment_type in ('rent', 'electricity', 'water', 'combined', 'deposit', 'other')),
  amount          numeric(10,2) not null,
  amount_paid     numeric(10,2) default 0,
  due_date        date not null,
  paid_date       date,
  billing_month   text not null,
  rent_amount     numeric(10,2) default 0,
  electric_amount numeric(10,2) default 0,
  water_amount    numeric(10,2) default 0,
  payment_method  text check (payment_method in ('Cash', 'GCash', 'Maya', 'Bank Transfer', 'Other')),
  reference_no    text,
  status          text not null default 'Pending'
                  check (status in ('Paid', 'Pending', 'Partial', 'Overdue', 'Waived')),
  notes           text,
  created_at      timestamptz default now(),
  updated_at      timestamptz default now()
);
