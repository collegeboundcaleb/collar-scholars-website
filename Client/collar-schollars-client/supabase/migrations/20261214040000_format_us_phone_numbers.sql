with existing_numbers as (
  select
    user_id,
    regexp_replace(phone, '[^0-9]', '', 'g') as digits
  from public.profiles
  where phone <> ''
),
valid_us_numbers as (
  select
    user_id,
    case
      when length(digits) = 11 and left(digits, 1) = '1' then substring(digits from 2)
      else digits
    end as digits
  from existing_numbers
  where length(digits) = 10
     or (length(digits) = 11 and left(digits, 1) = '1')
)
update public.profiles p
set phone = '(' || substring(n.digits from 1 for 3) || ') '
            || substring(n.digits from 4 for 3) || '-'
            || substring(n.digits from 7 for 4)
from valid_us_numbers n
where p.user_id = n.user_id;

create or replace function public.set_my_profile_phone(p_phone text)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_phone text := btrim(coalesce(p_phone, ''));
  v_digits text;
begin
  if auth.uid() is null then
    raise exception 'Sign in before updating your phone number' using errcode = '42501';
  end if;

  if v_phone <> '' then
    if v_phone !~ '^[0-9() -]+$' then
      raise exception 'Enter a 10-digit U.S. phone number' using errcode = '22023';
    end if;
    v_digits := regexp_replace(v_phone, '[^0-9]', '', 'g');
    if length(v_digits) <> 10 then
      raise exception 'Enter a 10-digit U.S. phone number' using errcode = '22023';
    end if;
    v_phone := '(' || substring(v_digits from 1 for 3) || ') '
               || substring(v_digits from 4 for 3) || '-'
               || substring(v_digits from 7 for 4);
  end if;

  update public.profiles
  set phone = v_phone, updated_at = now()
  where user_id = (select auth.uid());
  if not found then
    raise exception 'Account profile not found' using errcode = 'P0002';
  end if;
end;
$$;

revoke all on function public.set_my_profile_phone(text) from public;
grant execute on function public.set_my_profile_phone(text) to authenticated;
