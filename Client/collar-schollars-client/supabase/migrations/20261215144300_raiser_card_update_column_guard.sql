create or replace function public.guard_raiser_card_update_columns()
returns trigger
language plpgsql
set search_path = pg_catalog, public
as $$
declare
  v_role public.app_role := public.current_app_role();
  v_allowed_columns text[] := array[
    'raisers_name',
    'date_label',
    'bio',
    'instagram_url',
    'facebook_url'
  ]::text[];
begin
  if current_user in ('postgres', 'service_role', 'supabase_admin')
     or v_role = 'master' then
    return new;
  end if;

  if v_role = 'raiser'
     and (to_jsonb(new) - v_allowed_columns)
         is not distinct from
         (to_jsonb(old) - v_allowed_columns) then
    return new;
  end if;

  raise exception 'Raisers may only edit card name, date, biography, and social links'
    using errcode = '42501';
end;
$$;

drop trigger if exists guard_raiser_card_update_columns
  on public.raiser_cards;

create trigger guard_raiser_card_update_columns
before update on public.raiser_cards
for each row
execute function public.guard_raiser_card_update_columns();
