create function public.set_member_display_name(
  p_user_id uuid,
  p_first_name text,
  p_last_name text
)
returns text
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_first_name text := btrim(coalesce(p_first_name, ''));
  v_last_name text := btrim(coalesce(p_last_name, ''));
  v_display_name text;
begin
  if public.current_app_role() is distinct from 'master' then
    raise exception 'Only a Master can update another member''s name' using errcode = '42501';
  end if;
  if p_user_id is null then
    raise exception 'Choose a member account' using errcode = '22023';
  end if;
  if v_first_name = '' then
    raise exception 'First name is required' using errcode = '22023';
  end if;

  v_display_name := concat_ws(' ', v_first_name, nullif(v_last_name, ''));
  if char_length(v_display_name) > 80 then
    raise exception 'Keep the first and last name to 80 characters or fewer' using errcode = '22023';
  end if;

  update public.profiles
  set display_name = v_display_name,
      updated_at = now()
  where user_id = p_user_id;

  if not found then
    raise exception 'Member profile not found' using errcode = 'P0002';
  end if;

  return v_display_name;
end;
$$;

revoke all on function public.set_member_display_name(uuid, text, text) from public;
grant execute on function public.set_member_display_name(uuid, text, text) to authenticated;
