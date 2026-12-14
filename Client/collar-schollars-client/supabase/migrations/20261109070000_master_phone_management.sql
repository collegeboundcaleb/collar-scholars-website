create function public.set_member_phone(p_user_id uuid, p_phone text)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_phone text := btrim(coalesce(p_phone, ''));
begin
  if public.current_app_role() is distinct from 'master' then
    raise exception 'Only a Master can update another member’s phone number' using errcode = '42501';
  end if;
  if v_phone !~ '^[+0-9(). -]+$'
     or length(regexp_replace(v_phone, '[^0-9]', '', 'g')) not between 7 and 15 then
    raise exception 'Enter a valid phone number with 7 to 15 digits' using errcode = '22023';
  end if;

  update public.profiles
  set phone = v_phone, updated_at = now()
  where user_id = p_user_id;
  if not found then
    raise exception 'Account profile not found' using errcode = 'P0002';
  end if;
end;
$$;

revoke all on function public.set_member_phone(uuid, text) from public;
grant execute on function public.set_member_phone(uuid, text) to authenticated;
