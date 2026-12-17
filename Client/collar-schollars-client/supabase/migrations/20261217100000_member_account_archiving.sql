alter table public.profiles
  add column last_visited_at timestamptz,
  add column archived_at timestamptz,
  add column archive_reason text,
  add column archive_exempt_until timestamptz,
  add constraint profiles_archive_reason_check
    check (archive_reason is null or archive_reason in ('manual', 'inactive'));

grant select (last_visited_at, archived_at, archive_reason, archive_exempt_until)
  on public.profiles to authenticated;

update public.profiles profile
set last_visited_at = auth_user.last_sign_in_at
from auth.users auth_user
where auth_user.id = profile.user_id
  and auth_user.last_sign_in_at is not null;

create index profiles_archive_lookup_idx
  on public.profiles (archived_at, last_visited_at, created_at);

create function public.sync_profile_login_activity()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  if new.last_sign_in_at is not null
     and old.last_sign_in_at is distinct from new.last_sign_in_at then
    update public.profiles
    set last_visited_at = new.last_sign_in_at,
        archived_at = null,
        archive_reason = null,
        archive_exempt_until = null,
        updated_at = now()
    where user_id = new.id;
  end if;
  return new;
end;
$$;

create trigger sync_profile_login_activity
  after update of last_sign_in_at on auth.users
  for each row
  when (old.last_sign_in_at is distinct from new.last_sign_in_at)
  execute function public.sync_profile_login_activity();

create function public.set_profile_archive_status(
  p_user_id uuid,
  p_archived boolean
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_role public.app_role;
begin
  if public.current_app_role() is distinct from 'master' then
    raise exception 'Only a Master can archive or reinstate accounts' using errcode = '42501';
  end if;

  select role into v_role
  from public.profiles
  where user_id = p_user_id
  for update;
  if not found then
    raise exception 'Account profile not found' using errcode = 'P0002';
  end if;
  if v_role = 'master' then
    raise exception 'Master accounts cannot be archived' using errcode = '23514';
  end if;
  if p_archived is null then
    raise exception 'Choose whether to archive or reinstate the account' using errcode = '22023';
  end if;

  if p_archived then
    update public.profiles
    set archived_at = now(),
        archive_reason = 'manual',
        archive_exempt_until = null,
        updated_at = now()
    where user_id = p_user_id;
  else
    update public.profiles
    set archived_at = null,
        archive_reason = null,
        archive_exempt_until = now() + interval '30 days',
        updated_at = now()
    where user_id = p_user_id;
  end if;
end;
$$;

revoke all on function public.set_profile_archive_status(uuid, boolean) from public;
grant execute on function public.set_profile_archive_status(uuid, boolean) to authenticated;

create function public.archive_inactive_member_accounts()
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  update public.profiles
  set archived_at = now(),
      archive_reason = 'inactive',
      updated_at = now()
  where role <> 'master'
    and archived_at is null
    and greatest(
      coalesce(last_visited_at, created_at),
      coalesce(archive_exempt_until, created_at)
    ) <= now() - interval '30 days';
end;
$$;

revoke all on function public.archive_inactive_member_accounts() from public, anon, authenticated;

create function public.record_member_activity()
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

create extension if not exists pg_cron;

select cron.unschedule(jobid)
from cron.job
where jobname = 'archive-inactive-member-accounts';

select cron.schedule(
  'archive-inactive-member-accounts',
  '0 8 * * *',
  'select public.archive_inactive_member_accounts();'
);
