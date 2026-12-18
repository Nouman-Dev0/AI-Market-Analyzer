-- Daily limits for AI reports, because every Gemini call can cost money.
-- Safe to run more than once.

-- One row per person and day, and one with uid '*' for everybody together.
create table if not exists public.ai_usage ( -- Counts the AI reports of each person and day
  uid text not null, -- The person, or '*' for everybody
  day date not null, -- The day
  count integer not null, -- How many reports
  primary key (uid, day) -- One row for each person and day
);

-- No policies: the app cannot see or change this, only the function can.
alter table public.ai_usage enable row level security; -- Nobody can read it without permission
revoke all on public.ai_usage from anon, authenticated; -- The app has no permission
grant select, insert, update, delete on public.ai_usage to service_role; -- Only the server has permission

-- Counts one use and returns 'ok', or counts nothing and returns the limit
-- that was reached.
create or replace function public.take_ai_use( -- Counts one report, if the limit allows it
  p_uid text, -- The person
  p_user_limit integer default 20, -- Limit for one person
  p_total_limit integer default 500 -- Limit for everybody together
) returns text -- Returns a short text
language plpgsql -- Written in the database's own language
set search_path = '' -- Full names are needed, which is safer
as $$ -- The body starts here
declare -- The values used below
  today date := (now() at time zone 'utc')::date; -- Today's date in world time
begin -- The work starts here
  delete from public.ai_usage where day < today - 7; -- Deletes counts older than a week

  insert into public.ai_usage as u values (p_uid, today, 1) -- Starts counting for this person
    on conflict (uid, day) do update set count = u.count + 1 where u.count < p_user_limit; -- or adds one, when below the limit
  if not found then -- When nothing was counted
    return 'user-limit'; -- The person reached the limit
  end if; -- End of the check

  insert into public.ai_usage as u values ('*', today, 1) -- Starts counting for everybody
    on conflict (uid, day) do update set count = u.count + 1 where u.count < p_total_limit; -- or adds one, when below the limit
  if not found then -- When nothing was counted
    update public.ai_usage set count = count - 1 where uid = p_uid and day = today; -- Takes the person's count back
    return 'total-limit'; -- Everybody together reached the limit
  end if; -- End of the check

  return 'ok'; -- The report may be made
end; -- The work ends here
$$;

-- Gives one use back after a failure that was not the person's fault.
create or replace function public.return_ai_use(p_uid text) returns void -- Gives one report back after a failure
language sql -- Written in plain SQL
set search_path = '' -- Full names are needed, which is safer
as $$ -- The body starts here
  update public.ai_usage set count = count - 1 -- Takes one off
  where uid in (p_uid, '*') and day = (now() at time zone 'utc')::date and count > 0; -- for the person and for everybody, today
$$;

revoke execute on function public.take_ai_use(text, integer, integer) from public, anon, authenticated; -- Nobody can call this function
revoke execute on function public.return_ai_use(text) from public, anon, authenticated; -- Nobody can call this function
grant execute on function public.take_ai_use(text, integer, integer) to service_role; -- except the server
grant execute on function public.return_ai_use(text) to service_role; -- except the server
