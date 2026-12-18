-- Sellers' phone numbers, kept out of the listings that everybody can read.
-- Safe to run more than once.

create table if not exists public.seller_contacts (
  uid text primary key,
  phone text not null,
  updated_at timestamptz not null default now()
);

-- Which sellers a buyer contacted, for the daily limit. Deleted after a week.
create table if not exists public.contact_views (
  buyer_uid text not null,
  seller_uid text not null,
  day date not null,
  primary key (buyer_uid, day, seller_uid)
);

-- No policies: only the seller-contact function can read or change these.
alter table public.seller_contacts enable row level security;
alter table public.contact_views enable row level security;
revoke all on public.seller_contacts, public.contact_views from anon, authenticated;
grant select, insert, update, delete on public.seller_contacts, public.contact_views to service_role;

-- Returns {"result": "ok", "phone": "..."}, or the result 'no-contact' or
-- 'limit'. Contacting the same seller again on the same day is free.
create or replace function public.view_seller_contact(
  p_buyer text,
  p_seller text,
  p_limit integer default 20
) returns jsonb
language plpgsql
set search_path = ''
as $$
declare
  today date := (now() at time zone 'utc')::date;
  number text;
begin
  -- One at a time for each buyer, so that many requests at once cannot pass the limit.
  perform pg_advisory_xact_lock(hashtextextended(p_buyer, 0));
  delete from public.contact_views where day < today - 7;

  select phone into number from public.seller_contacts where uid = p_seller;
  if not found then
    return jsonb_build_object('result', 'no-contact');
  end if;

  if not exists (
    select 1 from public.contact_views
    where buyer_uid = p_buyer and seller_uid = p_seller and day = today
  ) then
    if (select count(*) from public.contact_views where buyer_uid = p_buyer and day = today) >= p_limit then
      return jsonb_build_object('result', 'limit');
    end if;
    insert into public.contact_views values (p_buyer, p_seller, today);
  end if;

  return jsonb_build_object('result', 'ok', 'phone', number);
end;
$$;

revoke execute on function public.view_seller_contact(text, text, integer) from public, anon, authenticated;
grant execute on function public.view_seller_contact(text, text, integer) to service_role;
