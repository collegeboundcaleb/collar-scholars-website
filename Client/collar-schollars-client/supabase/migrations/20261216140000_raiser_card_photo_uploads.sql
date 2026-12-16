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
    'facebook_url',
    'photo_path'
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

  raise exception 'Raisers may only edit card name, date, biography, social links, and photo'
    using errcode = '42501';
end;
$$;

create policy "Raisers can upload photos to their own folder"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'raiser-photos'
    and public.current_app_role() = 'raiser'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

create policy "Assigned Raisers can replace assigned card photos"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'raiser-photos'
    and public.current_app_role() = 'raiser'
    and exists (
      select 1
      from public.raiser_cards card
      join public.dogs dog
        on lower(btrim(dog.name)) = lower(btrim(card.dog_name))
      join public.dog_raisers dog_raiser on dog_raiser.dog_id = dog.id
      where card.photo_path = storage.objects.name
        and card.category in ('current', 'alumni')
        and dog_raiser.user_id = (select auth.uid())
    )
  );

create policy "Assigned Raisers can update assigned card photos"
  on storage.objects for update to authenticated
  using (
    bucket_id = 'raiser-photos'
    and public.current_app_role() = 'raiser'
    and exists (
      select 1
      from public.raiser_cards card
      join public.dogs dog
        on lower(btrim(dog.name)) = lower(btrim(card.dog_name))
      join public.dog_raisers dog_raiser on dog_raiser.dog_id = dog.id
      where card.photo_path = storage.objects.name
        and card.category in ('current', 'alumni')
        and dog_raiser.user_id = (select auth.uid())
    )
  )
  with check (
    bucket_id = 'raiser-photos'
    and public.current_app_role() = 'raiser'
    and exists (
      select 1
      from public.raiser_cards card
      join public.dogs dog
        on lower(btrim(dog.name)) = lower(btrim(card.dog_name))
      join public.dog_raisers dog_raiser on dog_raiser.dog_id = dog.id
      where card.photo_path = storage.objects.name
        and card.category in ('current', 'alumni')
        and dog_raiser.user_id = (select auth.uid())
    )
  );

create policy "Raisers can delete photos from their own folder"
  on storage.objects for delete to authenticated
  using (
    bucket_id = 'raiser-photos'
    and public.current_app_role() = 'raiser'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
