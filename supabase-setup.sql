-- Alafiyah Clinic System: secure per-account cloud storage
-- Run this entire script once in Supabase SQL Editor.
create table if not exists public.clinic_state (
  user_id uuid primary key references auth.users(id) on delete cascade,
  payload jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);
alter table public.clinic_state enable row level security;
drop policy if exists "Users can read their clinic state" on public.clinic_state;
create policy "Users can read their clinic state" on public.clinic_state for select to authenticated using (auth.uid() = user_id);
drop policy if exists "Users can create their clinic state" on public.clinic_state;
create policy "Users can create their clinic state" on public.clinic_state for insert to authenticated with check (auth.uid() = user_id);
drop policy if exists "Users can update their clinic state" on public.clinic_state;
create policy "Users can update their clinic state" on public.clinic_state for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
create or replace function public.set_clinic_state_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end;
$$;
drop trigger if exists clinic_state_updated_at on public.clinic_state;
create trigger clinic_state_updated_at before update on public.clinic_state for each row execute function public.set_clinic_state_updated_at();
grant select, insert, update on public.clinic_state to authenticated;
