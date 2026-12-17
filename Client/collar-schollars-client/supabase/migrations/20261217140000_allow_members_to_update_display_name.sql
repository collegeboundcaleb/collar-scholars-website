create function public.set_my_profile_display_name(p_display_name text)
returns text
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_user_id uuid := auth.uid();
  v_display_name text := btrim(coalesce(p_display_name, ''));
begin
  if v_user_id is null then
    raise exception 'Sign in before updating your displayed name' using errcode = '42501';
  end if;
  if v_display_name = '' or char_length(v_display_name) > 80 then
    raise exception 'Enter a name of 1 to 80 characters' using errcode = '22023';
  end if;

  update public.profiles
  set display_name = v_display_name,
      updated_at = now()
  where user_id = v_user_id;

  if not found then
    raise exception 'Account profile not found' using errcode = 'P0002';
  end if;

  return v_display_name;
end;
$$;

revoke all on function public.set_my_profile_display_name(text) from public;
grant execute on function public.set_my_profile_display_name(text) to authenticated;
