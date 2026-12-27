-- Referral codes and activity attribution for THRIFTRIOO.
alter table public.profiles add column if not exists referral_code text unique;
alter table public.profiles add column if not exists referred_by uuid references public.profiles(id);
alter table public.profiles add column if not exists referral_accepted_at timestamptz;
create or replace function public.make_referral_code(p_name text) returns text language sql volatile as $$
 select upper(regexp_replace(coalesce(p_name,'TRIOO'),'[^A-Za-z0-9]','','g')) || upper(substr(replace(gen_random_uuid()::text,'-',''),1,6));
$$;
update public.profiles set referral_code=public.make_referral_code(coalesce(full_name,'TRIOO')) where referral_code is null;
create table if not exists public.referral_login_events(
 id uuid primary key default gen_random_uuid(), referrer_id uuid not null references public.profiles(id) on delete cascade,
 referred_user_id uuid not null references public.profiles(id) on delete cascade,
 logged_in_at timestamptz not null default now()
);
alter table public.referral_login_events enable row level security;
drop policy if exists "referrers view referred login activity" on public.referral_login_events;
create policy "referrers view referred login activity" on public.referral_login_events for select to authenticated using(referrer_id=auth.uid() or public.is_admin());
create or replace function public.handle_new_user() returns trigger language plpgsql security definer set search_path=public as $$
declare v_referrer uuid; v_code text; v_role text;
begin
 v_role:=case when new.raw_user_meta_data->>'requested_role'='seller' then 'seller' else 'buyer' end;
 v_code:=upper(trim(coalesce(new.raw_user_meta_data->>'referral_code','')));
 if v_code<>'' then select id into v_referrer from public.profiles where referral_code=v_code limit 1; end if;
 insert into public.profiles(id,full_name,email,role,referral_code,referred_by,referral_accepted_at)
 values(new.id,coalesce(new.raw_user_meta_data->>'full_name',''),new.email,v_role,public.make_referral_code(coalesce(new.raw_user_meta_data->>'full_name','TRIOO')),v_referrer,case when v_referrer is null then null else now() end)
 on conflict(id) do update set email=excluded.email;
 return new;
end;$$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users for each row execute procedure public.handle_new_user();
create or replace function public.record_referral_login() returns void language plpgsql security definer set search_path=public as $$
begin
 insert into public.referral_login_events(referrer_id,referred_user_id)
 select referred_by,id from public.profiles where id=auth.uid() and referred_by is not null;
end;$$;
grant execute on function public.record_referral_login() to authenticated;
