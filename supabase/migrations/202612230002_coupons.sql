-- THRIFTRIOO coupon management: additive migration; run once in Supabase SQL Editor.
create table if not exists public.coupons (
 id uuid primary key default gen_random_uuid(),
 code text not null unique,
 discount_type text not null check (discount_type in ('percent','fixed')),
 discount_value numeric(12,2) not null check (discount_value > 0),
 min_order numeric(12,2) not null default 0 check (min_order >= 0),
 max_discount numeric(12,2) check (max_discount is null or max_discount >= 0),
 starts_at timestamptz, expires_at timestamptz,
 usage_limit integer check (usage_limit is null or usage_limit > 0),
 usage_count integer not null default 0 check (usage_count >= 0),
 is_active boolean not null default true,
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now(),
 constraint coupons_code_upper check (code = upper(code)),
 constraint coupons_valid_dates check (expires_at is null or starts_at is null or expires_at > starts_at)
);
alter table public.coupons enable row level security;
drop policy if exists "active coupons readable" on public.coupons;
drop policy if exists "admin manage coupons" on public.coupons;
create policy "active coupons readable" on public.coupons for select using (is_active or public.is_admin());
create policy "admin manage coupons" on public.coupons for all using (public.is_admin()) with check (public.is_admin());
create index if not exists coupons_code_idx on public.coupons(code);
