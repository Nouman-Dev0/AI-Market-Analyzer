-- Sellers' phone numbers, kept out of the listings that everybody can read.
-- Safe to run more than once.

create table if not exists public.seller_contacts ( -- The phone numbers of the sellers
  uid text primary key, -- The person
  phone text not null, -- The phone number
  updated_at timestamptz not null default now() -- When it was last changed
);

-- Which sellers a buyer contacted, for the daily limit. Deleted after a week.
create table if not exists public.contact_views ( -- Who contacted whom, for the daily limit
  buyer_uid text not null, -- The buyer
  seller_uid text not null, -- The seller
  day date not null, -- The day
  primary key (buyer_uid, day, seller_uid) -- One row for each buyer, day and seller
);

-- No policies: only the seller-contact function can read or change these.
alter table public.seller_contacts enable row level security; -- Nobody can read the numbers without permission
alter table public.contact_views enable row level security; -- Nobody can read the contacts without permission
revoke all on public.seller_contacts, public.contact_views from anon, authenticated; -- The app has no permission
grant select, insert, update, delete on public.seller_contacts, public.contact_views to service_role; -- Only the server has permission

-- Returns {"result": "ok", "phone": "..."}, or the result 'no-contact' or
-- 'limit'. Contacting the same seller again on the same day is free.
create or replace function public.view_seller_contact( -- Gives a buyer one phone number
  p_buyer text, -- The buyer
  p_seller text, -- The seller
  p_limit integer default 20 -- Limit for one day
) returns jsonb -- Returns JSON data
language plpgsql -- Written in the database's own language
set search_path = '' -- Full names are needed, which is safer
as $$ -- The body starts here
declare -- The values used below
  today date := (now() at time zone 'utc')::date; -- Today's date in world time
  number text; -- The phone number found
begin -- The work starts here
  -- One at a time for each buyer, so that many requests at once cannot pass the limit.
  perform pg_advisory_xact_lock(hashtextextended(p_buyer, 0)); -- Handles one request of a buyer at a time
  delete from public.contact_views where day < today - 7; -- Deletes entries older than a week

  select phone into number from public.seller_contacts where uid = p_seller; -- Looks up the number
  if not found then -- When nothing was counted
    return jsonb_build_object('result', 'no-contact'); -- The seller has no number
  end if; -- End of the check

  if not exists ( -- When there is no
    select 1 from public.contact_views -- entry
    where buyer_uid = p_buyer and seller_uid = p_seller and day = today -- for this buyer and seller today
  ) then -- then it counts as a new contact
    if (select count(*) from public.contact_views where buyer_uid = p_buyer and day = today) >= p_limit then -- When the limit is reached
      return jsonb_build_object('result', 'limit'); -- says so
    end if; -- End of the check
    insert into public.contact_views values (p_buyer, p_seller, today); -- Remembers this contact
  end if; -- End of the check

  return jsonb_build_object('result', 'ok', 'phone', number); -- Returns the phone number
end; -- The work ends here
$$;

revoke execute on function public.view_seller_contact(text, text, integer) from public, anon, authenticated; -- Nobody can call this function
grant execute on function public.view_seller_contact(text, text, integer) to service_role; -- except the server
