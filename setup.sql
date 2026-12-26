-- =====================================================================
-- Tzu Chi Cooperative voucher: shared database (Supabase)
-- Run this whole file once: Supabase -> SQL Editor -> New query -> Run
-- =====================================================================

-- Name matching ignores spaces, upper/lower case and full-width letters.
create or replace function public.nk(t text) returns text
language sql immutable as $$ select lower(regexp_replace(normalize(coalesce(t, ''), NFKC), '\s+', '', 'g')) $$;

-- Who may claim. Edit this list here (see the bottom of this file).
create table if not exists public.eligible (
  name_key text primary key,
  name     text not null
);

-- One row per claimed voucher. The primary key makes a second claim
-- of the same name impossible, even if two phones press at once.
create table if not exists public.claims (
  name_key   text primary key references public.eligible(name_key) on delete cascade,
  name       text not null,
  voucher_id text not null unique,
  claimed_at timestamptz not null default now()
);

-- Browsers can't touch the tables directly; only the 3 functions below.
alter table public.eligible enable row level security;
alter table public.claims   enable row level security;
revoke all on public.eligible, public.claims from anon, authenticated;

insert into public.eligible (name_key, name) values
  (public.nk('Valerie'),  'Valerie'),
  (public.nk('Dian'),     'Dian'),
  (public.nk('Nichelle'), 'Nichelle'),
  (public.nk('Jupan'),    'Jupan'),
  (public.nk('Sukay'),    'Sukay'),
  (public.nk('强清岚'), '强清岚'),
  (public.nk('換娃淋'), '換娃淋'),
  (public.nk('姿涵'), '姿涵'),
  (public.nk('shangtel malwandla hlungwane'), 'shangtel malwandla hlungwane'),
  (public.nk('livhuwani masindi'), 'livhuwani masindi'),
  (public.nk('kevin.g'), 'kevin.g'),
  (public.nk('febri'), 'febri'),
  (public.nk('febrianto'), 'febrianto'),
  (public.nk('hanni'), 'hanni'),
  (public.nk('titus'), 'titus'),
  (public.nk('Audy'), 'Audy'),
  (public.nk('廖晨宇'), '廖晨宇'),
  (public.nk('Andile princess'), 'Andile princess'),
  (public.nk('侯惠娟'), '侯惠娟'),
  (public.nk('gween'), 'gween'),
  (public.nk('teddy'), 'teddy'),
  (public.nk('venny'), 'venny')
on conflict (name_key) do nothing;

-- Claim a voucher. Returns OK (with the voucher), CLAIMED or NOT_ELIGIBLE.
create or replace function public.claim_voucher(p_name text) returns jsonb
language plpgsql volatile security definer set search_path = public, pg_temp as $$
declare
  e public.eligible;
  c public.claims;
begin
  select * into e from public.eligible where name_key = public.nk(p_name);
  if e.name_key is null then
    return jsonb_build_object('result', 'NOT_ELIGIBLE', 'now', clock_timestamp());
  end if;
  insert into public.claims (name_key, name, voucher_id, claimed_at)
  values (e.name_key, e.name, 'TC-' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 6)), clock_timestamp())
  on conflict (name_key) do nothing
  returning * into c;
  if c.name_key is null then
    return jsonb_build_object('result', 'CLAIMED', 'now', clock_timestamp());
  end if;
  return jsonb_build_object('result', 'OK', 'now', clock_timestamp(),
    'claim', jsonb_build_object('name', c.name, 'id', c.voucher_id, 'at', c.claimed_at));
end $$;

-- Check a name before the warning step: ELIGIBLE, CLAIMED or NOT_ELIGIBLE.
create or replace function public.check_name(p_name text) returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select jsonb_build_object('now', clock_timestamp(), 'result',
    case when not exists (select 1 from public.eligible where name_key = public.nk(p_name)) then 'NOT_ELIGIBLE'
         when exists (select 1 from public.claims where name_key = public.nk(p_name)) then 'CLAIMED'
         else 'ELIGIBLE' end,
    'name', (select name from public.eligible where name_key = public.nk(p_name)))
$$;

-- Everyone's redeemed list (names and times only).
create or replace function public.list_claims() returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select jsonb_build_object(
    'now', clock_timestamp(),
    'total', (select count(*) from public.eligible),
    'rows', coalesce((select jsonb_agg(jsonb_build_object('name', name, 'id', voucher_id, 'at', claimed_at) order by claimed_at)
                      from public.claims), '[]'::jsonb))
$$;

-- Reopen your own voucher after a refresh (needs your name AND voucher ID).
create or replace function public.my_voucher(p_name text, p_id text) returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select jsonb_build_object('now', clock_timestamp(), 'claim',
    (select jsonb_build_object('name', name, 'id', voucher_id, 'at', claimed_at)
       from public.claims where name_key = public.nk(p_name) and voucher_id = p_id))
$$;

revoke execute on all functions in schema public from public, anon, authenticated;
grant execute on function public.claim_voucher(text)    to anon, authenticated;
grant execute on function public.list_claims()          to anon, authenticated;
grant execute on function public.check_name(text)       to anon, authenticated;
grant execute on function public.my_voucher(text, text) to anon, authenticated;

-- ---------------------------------------------------------------------
-- Useful commands (run one at a time when needed)
-- ---------------------------------------------------------------------
-- See who claimed:      select name, voucher_id, claimed_at from public.claims order by claimed_at;
-- Clear ALL claims:     delete from public.claims;
-- Let one person again: delete from public.claims where name = 'Jupan';
-- Add a name:           insert into public.eligible values (public.nk('Budi'), 'Budi');
-- Remove a name:        delete from public.eligible where name = 'Budi';
