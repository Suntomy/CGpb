-- Global Pilgrim immutable double-entry ledger foundation.
-- Amounts are integer minor units (kobo/cents/satoshis as appropriate).
create extension if not exists pgcrypto;

create table if not exists public.gpb_profiles (
  user_id uuid primary key references auth.users(id) on delete restrict,
  full_name text not null,
  role text not null default 'customer' check (role in ('customer','admin','owner','staff')),
  kyc_status text not null default 'pending' check (kyc_status in ('pending','submitted','approved','rejected')),
  created_at timestamptz not null default now()
);

create table if not exists public.gpb_accounts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete restrict,
  account_number char(10) unique,
  currency char(3) not null,
  account_type text not null check (account_type in ('asset','liability','equity','revenue','expense')),
  purpose text not null,
  is_system boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.gpb_journal_entries (
  id uuid primary key default gen_random_uuid(),
  reference_id text not null unique,
  description text not null,
  status text not null default 'pending' check (status in ('pending','posted','reversed','failed')),
  idempotency_key text unique,
  external_provider text,
  external_transaction_id text,
  created_at timestamptz not null default now(),
  posted_at timestamptz
);

create table if not exists public.gpb_ledger_lines (
  id bigint generated always as identity primary key,
  journal_entry_id uuid not null references public.gpb_journal_entries(id) on delete restrict,
  account_id uuid not null references public.gpb_accounts(id) on delete restrict,
  amount_minor bigint not null check (amount_minor > 0),
  direction text not null check (direction in ('DEBIT','CREDIT')),
  currency char(3) not null,
  created_at timestamptz not null default now()
);
create index if not exists gpb_ledger_account_idx on public.gpb_ledger_lines(account_id, created_at);
create index if not exists gpb_ledger_journal_idx on public.gpb_ledger_lines(journal_entry_id);

create table if not exists public.gpb_payment_intents (
  reference text primary key,
  user_id uuid not null references auth.users(id) on delete restrict,
  provider text not null,
  amount_minor bigint not null check (amount_minor > 0),
  currency char(3) not null,
  status text not null default 'PENDING' check (status in ('PENDING','SETTLED','FAILED','REVERSED')),
  provider_order_id text,
  provider_transaction_id text unique,
  checkout_url text,
  created_at timestamptz not null default now(),
  settled_at timestamptz
);

create table if not exists public.gpb_admin_audit (
  id bigint generated always as identity primary key,
  actor_user_id uuid references auth.users(id) on delete restrict,
  action text not null,
  target_type text,
  target_id text,
  reason text not null,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

-- A posted journal entry must have equal debit and credit totals per currency.
create or replace function public.gpb_assert_journal_balanced(p_journal uuid)
returns void language plpgsql as $$
declare bad_count integer;
begin
  select count(*) into bad_count
  from (
    select currency,
      sum(amount_minor) filter (where direction='DEBIT') as debits,
      sum(amount_minor) filter (where direction='CREDIT') as credits,
      count(*) as lines
    from public.gpb_ledger_lines
    where journal_entry_id=p_journal group by currency
  ) x
  where x.lines < 2 or coalesce(x.debits,0) <> coalesce(x.credits,0);
  if bad_count > 0 then raise exception 'Journal entry is not balanced'; end if;
  if not exists(select 1 from public.gpb_ledger_lines where journal_entry_id=p_journal) then
    raise exception 'Journal entry has no ledger lines';
  end if;
end $$;

create or replace function public.gpb_post_journal(p_journal uuid)
returns void language plpgsql security definer set search_path=public as $$
declare current_status text;
begin
  select status into current_status from public.gpb_journal_entries
  where id=p_journal for update;
  if not found then raise exception 'Journal not found'; end if;
  if current_status='posted' then return; end if;
  if current_status <> 'pending' then raise exception 'Journal is not pending'; end if;
  perform public.gpb_assert_journal_balanced(p_journal);
  update public.gpb_journal_entries set status='posted', posted_at=now() where id=p_journal;
end $$;

-- Prevent mutation/deletion of financial lines. Corrections use reversing entries.
create or replace function public.gpb_reject_ledger_mutation()
returns trigger language plpgsql as $$
begin raise exception 'Ledger lines are immutable; create a reversing journal entry'; end $$;
drop trigger if exists gpb_ledger_immutable on public.gpb_ledger_lines;
create trigger gpb_ledger_immutable before update or delete on public.gpb_ledger_lines
for each row execute function public.gpb_reject_ledger_mutation();

alter table public.gpb_profiles enable row level security;
alter table public.gpb_accounts enable row level security;
alter table public.gpb_journal_entries enable row level security;
alter table public.gpb_ledger_lines enable row level security;
alter table public.gpb_payment_intents enable row level security;
alter table public.gpb_admin_audit enable row level security;

-- Default deny: add narrowly scoped policies only after role/ownership tests.
