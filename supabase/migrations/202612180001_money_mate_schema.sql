-- MONEY MATE database schema
-- Apply once in Supabase SQL Editor for the MONEY MATE project.
-- All personal financial rows are protected by per-user RLS.

create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default '',
  currency_code text not null default 'THB' check (currency_code = 'THB'),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.categories (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete cascade,
  name text not null,
  type text not null check (type in ('income','expense')),
  icon text not null default 'category',
  color text not null default '#176B50',
  is_default boolean not null default false,
  created_at timestamptz not null default now(),
  constraint categories_owner_name_type_unique unique (user_id, name, type)
);

create table if not exists public.transactions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  category_id uuid references public.categories(id) on delete set null,
  title text not null check (char_length(trim(title)) between 1 and 120),
  amount numeric(14,2) not null check (amount > 0),
  type text not null check (type in ('income','expense')),
  transaction_date date not null default current_date,
  note text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.budgets (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  category_id uuid references public.categories(id) on delete set null,
  name text not null,
  amount numeric(14,2) not null check (amount > 0),
  period text not null default 'monthly' check (period in ('weekly','monthly','yearly')),
  start_date date not null default date_trunc('month', current_date)::date,
  end_date date,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (end_date is null or end_date >= start_date)
);

create table if not exists public.savings_goals (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  name text not null,
  target_amount numeric(14,2) not null check (target_amount > 0),
  current_amount numeric(14,2) not null default 0 check (current_amount >= 0),
  target_date date,
  note text not null default '',
  is_completed boolean generated always as (current_amount >= target_amount) stored,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Upgrade older installations safely.
alter table public.transactions add column if not exists category_id uuid references public.categories(id) on delete set null;
alter table public.transactions add column if not exists updated_at timestamptz not null default now();
alter table public.transactions add column if not exists note text not null default '';

-- Indexes for user-scoped queries and date ordering.
create index if not exists transactions_user_date_idx
  on public.transactions (user_id, transaction_date desc);
create index if not exists budgets_user_idx
  on public.budgets (user_id);
create index if not exists savings_goals_user_idx
  on public.savings_goals (user_id);

-- Automatically create a profile for every newly registered Auth user.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name, currency_code)
  values (
    new.id,
    coalesce(nullif(trim(new.raw_user_meta_data ->> 'display_name'), ''), split_part(new.email, '@', 1)),
    'THB'
  )
  on conflict (id) do update
    set display_name = excluded.display_name,
        updated_at = now();
  return new;
end;
$$;

drop trigger if exists on_auth_user_created_money_mate on auth.users;
create trigger on_auth_user_created_money_mate
after insert on auth.users
for each row execute function public.handle_new_user();

-- Default categories are shared read-only choices.
insert into public.categories (user_id, name, type, icon, is_default)
select null, seed.name, seed.type, seed.icon, true
from (values
  ('เงินเดือน', 'income', 'payments'),
  ('รายได้เสริม', 'income', 'work'),
  ('ของขวัญ', 'income', 'redeem'),
  ('อาหาร', 'expense', 'restaurant'),
  ('เดินทาง', 'expense', 'directions_car'),
  ('ที่พัก', 'expense', 'home'),
  ('ช้อปปิ้ง', 'expense', 'shopping_bag'),
  ('สุขภาพ', 'expense', 'health_and_safety'),
  ('บิลและสาธารณูปโภค', 'expense', 'receipt'),
  ('อื่น ๆ', 'expense', 'category')
) as seed(name, type, icon)
where not exists (
  select 1 from public.categories existing
  where existing.user_id is null
    and existing.name = seed.name
    and existing.type = seed.type
);

revoke all on function public.handle_new_user() from public, anon, authenticated;

alter table public.profiles enable row level security;
alter table public.categories enable row level security;
alter table public.transactions enable row level security;
alter table public.budgets enable row level security;
alter table public.savings_goals enable row level security;

-- Remove any legacy policies on these tables before applying the owner-only
-- policy set below. PostgreSQL combines permissive policies with OR, so leaving
-- an old broad policy in place could unintentionally expose user data.
do $$
declare
  policy_row record;
begin
  for policy_row in
    select schemaname, tablename, policyname
    from pg_policies
    where schemaname = 'public'
      and tablename in ('profiles', 'categories', 'transactions', 'budgets', 'savings_goals')
  loop
    execute format(
      'drop policy if exists %I on %I.%I',
      policy_row.policyname,
      policy_row.schemaname,
      policy_row.tablename
    );
  end loop;
end
$$;

-- Profiles: users can only see and change their own profile.
drop policy if exists "profiles_select_own" on public.profiles;
create policy "profiles_select_own" on public.profiles
for select to authenticated using ((select auth.uid()) = id);
drop policy if exists "profiles_insert_own" on public.profiles;
create policy "profiles_insert_own" on public.profiles
for insert to authenticated with check ((select auth.uid()) = id);
drop policy if exists "profiles_update_own" on public.profiles;
create policy "profiles_update_own" on public.profiles
for update to authenticated using ((select auth.uid()) = id)
with check ((select auth.uid()) = id);

-- Categories: everyone signed in can read defaults; owners manage their own.
drop policy if exists "categories_read_defaults_and_own" on public.categories;
create policy "categories_read_defaults_and_own" on public.categories
for select to authenticated using (user_id is null or user_id = (select auth.uid()));
drop policy if exists "categories_insert_own" on public.categories;
create policy "categories_insert_own" on public.categories
for insert to authenticated with check (user_id = (select auth.uid()) and is_default = false);
drop policy if exists "categories_update_own" on public.categories;
create policy "categories_update_own" on public.categories
for update to authenticated using (user_id = (select auth.uid()))
with check (user_id = (select auth.uid()) and is_default = false);
drop policy if exists "categories_delete_own" on public.categories;
create policy "categories_delete_own" on public.categories
for delete to authenticated using (user_id = (select auth.uid()) and is_default = false);

-- Financial records: every operation is restricted to the signed-in owner.
drop policy if exists "transactions_select_own" on public.transactions;
create policy "transactions_select_own" on public.transactions
for select to authenticated using ((select auth.uid()) = user_id);
drop policy if exists "transactions_insert_own" on public.transactions;
create policy "transactions_insert_own" on public.transactions
for insert to authenticated with check ((select auth.uid()) = user_id);
drop policy if exists "transactions_update_own" on public.transactions;
create policy "transactions_update_own" on public.transactions
for update to authenticated using ((select auth.uid()) = user_id)
with check ((select auth.uid()) = user_id);
drop policy if exists "transactions_delete_own" on public.transactions;
create policy "transactions_delete_own" on public.transactions
for delete to authenticated using ((select auth.uid()) = user_id);

drop policy if exists "budgets_all_own" on public.budgets;
create policy "budgets_all_own" on public.budgets
for all to authenticated using ((select auth.uid()) = user_id)
with check ((select auth.uid()) = user_id);

drop policy if exists "savings_goals_all_own" on public.savings_goals;
create policy "savings_goals_all_own" on public.savings_goals
for all to authenticated using ((select auth.uid()) = user_id)
with check ((select auth.uid()) = user_id);

-- Explicit Data API privileges (RLS still controls each row).
grant usage on schema public to authenticated;
grant select, insert, update, delete on public.profiles to authenticated;
grant select, insert, update, delete on public.categories to authenticated;
grant select, insert, update, delete on public.transactions to authenticated;
grant select, insert, update, delete on public.budgets to authenticated;
grant select, insert, update, delete on public.savings_goals to authenticated;
