-- Initial server schema for two-manager synchronization.
-- Apply only after creating a private Supabase project and configuring Auth.
create extension if not exists pgcrypto;

create table if not exists public.pharmacies (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  currency text not null default 'EGP',
  created_at timestamptz not null default now()
);

create table if not exists public.pharmacy_members (
  pharmacy_id uuid references public.pharmacies(id) on delete cascade,
  user_id uuid references auth.users(id) on delete cascade,
  role text not null check (role in ('owner','manager')),
  primary key (pharmacy_id,user_id)
);

create table if not exists public.products (
  id uuid primary key default gen_random_uuid(),
  pharmacy_id uuid not null references public.pharmacies(id) on delete cascade,
  name text not null,
  barcode text,
  quantity integer not null default 0 check (quantity >= 0),
  cost_price numeric(12,2) not null default 0,
  sale_price numeric(12,2) not null default 0,
  min_quantity integer not null default 5,
  updated_at timestamptz not null default now(),
  unique(pharmacy_id, barcode)
);

create table if not exists public.sales (
  id uuid primary key default gen_random_uuid(),
  pharmacy_id uuid not null references public.pharmacies(id) on delete cascade,
  device_operation_id uuid not null,
  total numeric(12,2) not null,
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  unique(pharmacy_id, device_operation_id)
);

create table if not exists public.sale_items (
  id uuid primary key default gen_random_uuid(),
  sale_id uuid not null references public.sales(id) on delete cascade,
  product_id uuid not null references public.products(id),
  quantity integer not null check(quantity > 0),
  unit_price numeric(12,2) not null
);

create table if not exists public.audit_logs (
  id uuid primary key default gen_random_uuid(),
  pharmacy_id uuid not null references public.pharmacies(id) on delete cascade,
  user_id uuid references auth.users(id),
  action text not null,
  entity text not null,
  entity_id text,
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

alter table public.pharmacies enable row level security;
alter table public.pharmacy_members enable row level security;
alter table public.products enable row level security;
alter table public.sales enable row level security;
alter table public.sale_items enable row level security;
alter table public.audit_logs enable row level security;

-- Membership helper. Policies intentionally restrict all records to pharmacy members.
create or replace function public.is_pharmacy_member(target_pharmacy uuid)
returns boolean language sql stable security definer set search_path=public
as $$ select exists(select 1 from public.pharmacy_members m
 where m.pharmacy_id=target_pharmacy and m.user_id=auth.uid()); $$;

create policy "members read own pharmacy" on public.pharmacies
for select using (exists(select 1 from public.pharmacy_members m where m.pharmacy_id=id and m.user_id=auth.uid()));

create policy "members read membership" on public.pharmacy_members
for select using (user_id=auth.uid() or public.is_pharmacy_member(pharmacy_id));

create policy "members manage products" on public.products
for all using (public.is_pharmacy_member(pharmacy_id))
with check (public.is_pharmacy_member(pharmacy_id));

create policy "members manage sales" on public.sales
for all using (public.is_pharmacy_member(pharmacy_id))
with check (public.is_pharmacy_member(pharmacy_id));

create policy "members manage sale items" on public.sale_items
for all using (exists(select 1 from public.sales s where s.id=sale_id and public.is_pharmacy_member(s.pharmacy_id)))
with check (exists(select 1 from public.sales s where s.id=sale_id and public.is_pharmacy_member(s.pharmacy_id)));

create policy "members read audit" on public.audit_logs
for select using (public.is_pharmacy_member(pharmacy_id));

create policy "members append audit" on public.audit_logs
for insert with check (public.is_pharmacy_member(pharmacy_id));
