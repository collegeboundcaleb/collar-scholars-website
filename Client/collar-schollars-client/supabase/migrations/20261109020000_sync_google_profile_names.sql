create or replace function public.create_profile_for_new_user()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  insert into public.profiles (user_id, email, display_name)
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
    )
  )
  on conflict (user_id) do nothing;
  return new;
end;
$$;

insert into public.profiles (user_id, email, display_name)
select
  u.id,
  coalesce(u.email, ''),
  coalesce(
    nullif(btrim(concat_ws(
      ' ',
      nullif(btrim(u.raw_user_meta_data ->> 'given_name'), ''),
      nullif(btrim(u.raw_user_meta_data ->> 'family_name'), '')
    )), ''),
    nullif(btrim(u.raw_user_meta_data ->> 'full_name'), ''),
    nullif(btrim(u.raw_user_meta_data ->> 'name'), ''),
    nullif(btrim(u.raw_user_meta_data ->> 'display_name'), ''),
    ''
  )
from auth.users u
left join public.profiles p on p.user_id = u.id
where p.user_id is null
on conflict (user_id) do nothing;

update public.profiles p
set display_name = coalesce(
      nullif(btrim(concat_ws(
        ' ',
        nullif(btrim(u.raw_user_meta_data ->> 'given_name'), ''),
        nullif(btrim(u.raw_user_meta_data ->> 'family_name'), '')
      )), ''),
      nullif(btrim(u.raw_user_meta_data ->> 'full_name'), ''),
      nullif(btrim(u.raw_user_meta_data ->> 'name'), ''),
      nullif(btrim(u.raw_user_meta_data ->> 'display_name'), ''),
      p.display_name
    ),
    updated_at = now()
from auth.users u
where p.user_id = u.id
  and btrim(p.display_name) = '';
