-- Daily limits for AI reports, because every Gemini call can cost money.
-- Safe to run more than once.

-- One row per person and day, and one with uid '*' for everybody together.
create table if not exists public.ai_usage (
  uid text not null,
  day date not null,
  count integer not null,
  primary key (uid, day)
);

-- No policies: the app cannot see or change this, only the function can.
alter table public.ai_usage enable row level security;
revoke all on public.ai_usage from anon, authenticated;
grant select, insert, update, delete on public.ai_usage to service_role;

-- Counts one use and returns 'ok', or counts nothing and returns the limit
-- that was reached.
create or replace function public.take_ai_use(
  p_uid text,
  p_user_limit integer default 20,
  p_total_limit integer default 500
) returns text
language plpgsql
set search_path = ''
as $$
declare
  today date := (now() at time zone 'utc')::date;
begin
  delete from public.ai_usage where day < today - 7;

  insert into public.ai_usage as u values (p_uid, today, 1)
    on conflict (uid, day) do update set count = u.count + 1 where u.count < p_user_limit;
  if not found then
    return 'user-limit';
  end if;

  insert into public.ai_usage as u values ('*', today, 1)
    on conflict (uid, day) do update set count = u.count + 1 where u.count < p_total_limit;
  if not found then
    update public.ai_usage set count = count - 1 where uid = p_uid and day = today;
    return 'total-limit';
  end if;

  return 'ok';
end;
$$;

-- Gives one use back after a failure that was not the person's fault.
create or replace function public.return_ai_use(p_uid text) returns void
language sql
set search_path = ''
as $$
  update public.ai_usage set count = count - 1
  where uid in (p_uid, '*') and day = (now() at time zone 'utc')::date and count > 0;
$$;

revoke execute on function public.take_ai_use(text, integer, integer) from public, anon, authenticated;
revoke execute on function public.return_ai_use(text) from public, anon, authenticated;
grant execute on function public.take_ai_use(text, integer, integer) to service_role;
grant execute on function public.return_ai_use(text) to service_role;
