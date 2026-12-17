create or replace function public.record_member_activity()
returns timestamptz
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_user_id uuid := auth.uid();
  v_last_visited_at timestamptz;
begin
  if v_user_id is null then
    raise exception 'Sign in before recording portal activity' using errcode = '42501';
  end if;

  update public.profiles
  set last_visited_at = now(),
      archived_at = null,
      archive_reason = null,
      archive_exempt_until = null,
      updated_at = now()
  where user_id = v_user_id
    and (
      last_visited_at is null
      or last_visited_at <= now() - interval '15 minutes'
      or archived_at is not null
    )
  returning last_visited_at into v_last_visited_at;

  if not found then
    select last_visited_at into v_last_visited_at
    from public.profiles
    where user_id = v_user_id;
    if not found then
      raise exception 'Account profile not found' using errcode = 'P0002';
    end if;
  end if;

  return v_last_visited_at;
end;
$$;

revoke all on function public.record_member_activity() from public;
grant execute on function public.record_member_activity() to authenticated;
