with phone_digits as (
  select
    user_id,
    regexp_replace(phone, '[^0-9]', '', 'g') as digits
  from public.profiles
  where phone <> ''
)
update public.profiles p
set phone = case
  when length(phone_digits.digits) = 10 then
    '(' || substr(phone_digits.digits, 1, 3) || ') '
      || substr(phone_digits.digits, 4, 3) || '-'
      || substr(phone_digits.digits, 7, 4)
  else ''
end
from phone_digits
where p.user_id = phone_digits.user_id;

alter table public.profiles
  drop constraint profiles_phone_format,
  add constraint profiles_phone_format
    check (
      phone = ''
      or phone ~ '^\([0-9]{3}\) [0-9]{3}-[0-9]{4}$'
    );

create or replace function public.create_profile_for_new_user()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_phone text := coalesce(new.raw_user_meta_data ->> 'phone', '');
begin
  if v_phone !~ '^\([0-9]{3}\) [0-9]{3}-[0-9]{4}$' then
    v_phone := '';
  end if;

  insert into public.profiles (user_id, email, display_name, phone)
  values (
    new.id,
    coalesce(new.email, ''),
    coalesce(
      nullif(btrim(concat_ws(
        ' ',
        nullif(btrim(new.raw_user_meta_data ->> 'given_name'), ''),
        nullif(btrim(new.raw_user_meta_data ->> 'family_name'), '')
      )), ''),
      nullif(btrim(new.raw_user_meta_data ->> 'full_name'), ''),
      nullif(btrim(new.raw_user_meta_data ->> 'name'), ''),
      nullif(btrim(new.raw_user_meta_data ->> 'display_name'), ''),
      ''
    ),
    v_phone
  )
  on conflict (user_id) do nothing;
  return new;
end;
$$;

create or replace function public.set_profile_phone(p_phone text)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_phone text := btrim(coalesce(p_phone, ''));
begin
  if auth.uid() is null then
    raise exception 'Sign in before updating your phone number' using errcode = '42501';
  end if;
  if v_phone !~ '^\([0-9]{3}\) [0-9]{3}-[0-9]{4}$' then
    raise exception 'Enter a U.S. phone number in the format (405) 404-8425' using errcode = '22023';
  end if;

  update public.profiles
  set phone = v_phone, updated_at = now()
  where user_id = (select auth.uid());
  if not found then
    raise exception 'Account profile not found' using errcode = 'P0002';
  end if;
end;
$$;

create or replace function public.set_member_phone(p_user_id uuid, p_phone text)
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
  if v_phone !~ '^\([0-9]{3}\) [0-9]{3}-[0-9]{4}$' then
    raise exception 'Enter a U.S. phone number in the format (405) 404-8425' using errcode = '22023';
  end if;

  update public.profiles
  set phone = v_phone, updated_at = now()
  where user_id = p_user_id;
  if not found then
    raise exception 'Account profile not found' using errcode = 'P0002';
  end if;
end;
$$;
