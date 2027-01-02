-- Alafiyah Company Ledger: independent tables in the existing Supabase project
create extension if not exists pgcrypto;

create table if not exists public.companies (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  name text not null,
  contact text,
  phone text,
  opening_balance numeric(14,2) not null default 0 check (opening_balance >= 0),
  notes text,
  created_at timestamptz not null default now(),
  unique (id, user_id)
);

create table if not exists public.company_withdrawals (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  company_id uuid not null,
  date date not null default current_date,
  reference text not null,
  notes text,
  items jsonb not null default '[]'::jsonb,
  total numeric(14,2) not null default 0 check (total >= 0),
  created_at timestamptz not null default now(),
  constraint company_withdrawals_company_owner_fk
    foreign key (company_id, user_id) references public.companies(id, user_id) on delete restrict
);

create table if not exists public.company_invoices (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  company_id uuid not null,
  date date not null default current_date,
  reference text not null,
  notes text,
  items jsonb not null default '[]'::jsonb,
  total numeric(14,2) not null default 0 check (total >= 0),
  created_at timestamptz not null default now(),
  constraint company_invoices_company_owner_fk
    foreign key (company_id, user_id) references public.companies(id, user_id) on delete restrict
);

create table if not exists public.company_payments (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  company_id uuid not null,
  date date not null default current_date,
  amount numeric(14,2) not null check (amount > 0),
  receipt_no text not null,
  method text not null default 'نقداً',
  notes text,
  created_at timestamptz not null default now(),
  constraint company_payments_company_owner_fk
    foreign key (company_id, user_id) references public.companies(id, user_id) on delete restrict
);

create index if not exists company_withdrawals_user_company_date_idx on public.company_withdrawals(user_id, company_id, date);
create index if not exists company_invoices_user_company_date_idx on public.company_invoices(user_id, company_id, date);
create index if not exists company_payments_user_company_date_idx on public.company_payments(user_id, company_id, date);

alter table public.companies enable row level security;
alter table public.company_withdrawals enable row level security;
alter table public.company_invoices enable row level security;
alter table public.company_payments enable row level security;

drop policy if exists "companies_owner_all" on public.companies;
create policy "companies_owner_all" on public.companies for all to authenticated
using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "company_withdrawals_owner_all" on public.company_withdrawals;
create policy "company_withdrawals_owner_all" on public.company_withdrawals for all to authenticated
using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "company_invoices_owner_all" on public.company_invoices;
create policy "company_invoices_owner_all" on public.company_invoices for all to authenticated
using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "company_payments_owner_all" on public.company_payments;
create policy "company_payments_owner_all" on public.company_payments for all to authenticated
using (auth.uid() = user_id) with check (auth.uid() = user_id);

grant select, insert, update, delete on public.companies to authenticated;
grant select, insert, update, delete on public.company_withdrawals to authenticated;
grant select, insert, update, delete on public.company_invoices to authenticated;
grant select, insert, update, delete on public.company_payments to authenticated;
