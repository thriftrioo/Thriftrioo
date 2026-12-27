-- Seller identity review queue. Store only a masked ID reference in this table.
create table if not exists public.seller_verification_requests (
  id uuid primary key default gen_random_uuid(),
  seller_id uuid not null references public.profiles(id) on delete cascade,
  seller_email text,
  legal_name text not null,
  mobile text not null check (mobile ~ '^[0-9]{10}$'),
  store_name text not null,
  address text not null,
  city text not null,
  state text not null,
  id_type text not null check (id_type in ('PAN','Aadhaar')),
  id_last4 text not null check (id_last4 ~ '^[A-Z0-9]{4}$'),
  status text not null default 'pending' check (status in ('pending','approved','declined')),
  decline_reason text,
  submitted_at timestamptz not null default now(),
  reviewed_at timestamptz,
  reviewed_by uuid references public.profiles(id)
);
create index if not exists seller_verification_requests_seller_idx on public.seller_verification_requests(seller_id, submitted_at desc);
create index if not exists seller_verification_requests_status_idx on public.seller_verification_requests(status, submitted_at desc);
alter table public.seller_verification_requests enable row level security;
grant select, insert on public.seller_verification_requests to authenticated;
grant update on public.seller_verification_requests to authenticated;
drop policy if exists "seller reads own verification requests or admin" on public.seller_verification_requests;
create policy "seller reads own verification requests or admin" on public.seller_verification_requests for select to authenticated using (seller_id = auth.uid() or public.is_admin());
drop policy if exists "seller submits own pending verification request" on public.seller_verification_requests;
create policy "seller submits own pending verification request" on public.seller_verification_requests for insert to authenticated with check (seller_id = auth.uid() and status = 'pending' and reviewed_at is null and reviewed_by is null);
drop policy if exists "admin reviews seller verification requests" on public.seller_verification_requests;
create policy "admin reviews seller verification requests" on public.seller_verification_requests for update to authenticated using (public.is_admin()) with check (public.is_admin());

-- Enforce approval at database level, not only in the React interface.
drop policy if exists "seller insert own product" on public.products;
create policy "approved seller insert own product" on public.products
for insert to authenticated
with check (
  seller_id = auth.uid()
  and exists (select 1 from public.profiles p where p.id = auth.uid() and p.role in ('seller','admin'))
  and (public.is_admin() or exists (select 1 from public.seller_verification_requests v where v.seller_id = auth.uid() and v.status = 'approved'))
);
drop policy if exists "seller update own product or admin" on public.products;
create policy "approved seller update own product or admin" on public.products
for update to authenticated
using (seller_id = auth.uid() and exists (select 1 from public.seller_verification_requests v where v.seller_id = auth.uid() and v.status = 'approved') or public.is_admin())
with check (seller_id = auth.uid() and exists (select 1 from public.seller_verification_requests v where v.seller_id = auth.uid() and v.status = 'approved') or public.is_admin());
