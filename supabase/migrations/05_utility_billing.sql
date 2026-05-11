-- ============================================================
-- Migration 05: Utility Rate Configs & Utility Bills
-- ============================================================

create table public.utility_rate_configs (
  id                     uuid default uuid_generate_v4() primary key,
  landlord_id            uuid references public.profiles(id) on delete cascade not null unique,
  elec_generation_rate   numeric(8,4) not null default 11.80,
  elec_distribution_rate numeric(8,4) not null default 1.85,
  elec_taxes_rate        numeric(8,4) not null default 2.10,
  elec_fixed_charge      numeric(8,2) not null default 40.00,
  elec_markup_pct        numeric(5,2) not null default 0,
  water_utility          text not null default 'Maynilad'
                         check (water_utility in ('Maynilad', 'Manila Water', 'Custom')),
  water_base_rate        numeric(8,4) not null default 26.30,
  water_env_fee          numeric(8,4) not null default 5.50,
  water_sewer_charge     numeric(8,4) not null default 3.20,
  water_minimum_charge   numeric(8,2) not null default 180.00,
  water_markup_pct       numeric(5,2) not null default 0,
  updated_at             timestamptz default now()
);

create table public.utility_bills (
  id                uuid default uuid_generate_v4() primary key,
  tenant_id         uuid references public.tenants(id) on delete cascade not null,
  landlord_id       uuid references public.profiles(id) on delete cascade not null,
  room_id           uuid references public.rooms(id) on delete set null,
  billing_month     text not null,
  utility_type      text not null check (utility_type in ('electricity', 'water')),
  previous_reading  numeric(10,2) not null,
  current_reading   numeric(10,2) not null,
  consumption       numeric(10,2) generated always as (current_reading - previous_reading) stored,
  reading_date      date not null default current_date,
  reading_photo_url text,
  base_amount       numeric(10,2) not null default 0,
  surcharges        numeric(10,2) not null default 0,
  fixed_charge      numeric(10,2) not null default 0,
  markup_amount     numeric(10,2) not null default 0,
  total_amount      numeric(10,2) generated always as
                    (base_amount + surcharges + fixed_charge + markup_amount) stored,
  rate_snapshot     jsonb not null default '{}',
  payment_id        uuid references public.payments(id) on delete set null,
  status            text not null default 'Unpaid'
                    check (status in ('Unpaid', 'Included', 'Paid', 'Waived')),
  notes             text,
  created_at        timestamptz default now(),
  updated_at        timestamptz default now(),
  unique (tenant_id, billing_month, utility_type)
);

create or replace function public.calculate_utility_bill()
returns trigger as $$
declare
  cfg public.utility_rate_configs%rowtype;
  cons numeric;
  base numeric;
  surcharge numeric;
  fixed numeric;
  markup numeric;
  snapshot jsonb;
begin
  select * into cfg from public.utility_rate_configs
  where landlord_id = new.landlord_id;

  if not found then
    return new;
  end if;

  cons := new.current_reading - new.previous_reading;

  if new.utility_type = 'electricity' then
    base      := cons * cfg.elec_generation_rate;
    surcharge := cons * (cfg.elec_distribution_rate + cfg.elec_taxes_rate);
    fixed     := cfg.elec_fixed_charge;
    markup    := (base + surcharge + fixed) * (cfg.elec_markup_pct / 100);
    snapshot  := jsonb_build_object(
      'generation_rate',   cfg.elec_generation_rate,
      'distribution_rate', cfg.elec_distribution_rate,
      'taxes_rate',        cfg.elec_taxes_rate,
      'fixed_charge',      cfg.elec_fixed_charge,
      'markup_pct',        cfg.elec_markup_pct
    );
  elsif new.utility_type = 'water' then
    base      := cons * cfg.water_base_rate;
    surcharge := cons * (cfg.water_env_fee + cfg.water_sewer_charge);
    fixed     := cfg.water_minimum_charge;
    markup    := (base + surcharge + fixed) * (cfg.water_markup_pct / 100);
    snapshot  := jsonb_build_object(
      'utility',        cfg.water_utility,
      'base_rate',      cfg.water_base_rate,
      'env_fee',        cfg.water_env_fee,
      'sewer_charge',   cfg.water_sewer_charge,
      'minimum_charge', cfg.water_minimum_charge,
      'markup_pct',     cfg.water_markup_pct
    );
  end if;

  new.base_amount   := round(coalesce(base, 0), 2);
  new.surcharges    := round(coalesce(surcharge, 0), 2);
  new.fixed_charge  := round(coalesce(fixed, 0), 2);
  new.markup_amount := round(coalesce(markup, 0), 2);
  new.rate_snapshot := coalesce(snapshot, '{}');

  return new;
end;
$$ language plpgsql;

create trigger before_utility_bill_insert
  before insert on public.utility_bills
  for each row execute function public.calculate_utility_bill();
