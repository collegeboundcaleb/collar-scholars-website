create or replace function public.save_managed_dog(
  p_dog_id uuid,
  p_name text,
  p_active boolean,
  p_raiser_user_ids uuid[]
)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_dog_id uuid;
begin
  perform pg_advisory_xact_lock(hashtextextended('set_profile_role', 0));

  if public.current_app_role() is distinct from 'master' then
    raise exception 'Only a Master can manage dog assignments' using errcode = '42501';
  end if;
  if p_name is null or length(btrim(p_name)) not between 1 and 80 then
    raise exception 'Enter a dog name (up to 80 characters)' using errcode = '22023';
  end if;
  if exists (
    select 1
    from unnest(coalesce(p_raiser_user_ids, '{}'::uuid[])) selected(user_id)
    left join public.profiles p on p.user_id = selected.user_id
    where p.user_id is null or p.role <> 'raiser'
  ) then
    raise exception 'Every assigned account must have the Raiser role' using errcode = '22023';
  end if;

  if p_dog_id is null then
    insert into public.dogs (name, active)
    values (btrim(p_name), coalesce(p_active, true))
    returning id into v_dog_id;
  else
    if not coalesce(p_active, true) and exists (
      select 1
      from public.sitting_requests sr
      join public.availability_blocks b on b.id = sr.block_id
      where b.dog_id = p_dog_id
        and sr.status in ('pending', 'accepted')
        and sr.completed_at is null
    ) then
      raise exception 'Resolve pending or accepted sittings before deactivating this dog' using errcode = '23514';
    end if;

    if exists (
      select 1
      from public.sitting_requests sr
      join public.availability_blocks b on b.id = sr.block_id
      where b.dog_id = p_dog_id
        and sr.status in ('pending', 'accepted')
        and sr.completed_at is null
    ) and exists (
      select 1
      from public.dog_raisers current_assignment
      where current_assignment.dog_id = p_dog_id
        and not (current_assignment.user_id = any(coalesce(p_raiser_user_ids, '{}'::uuid[])))
    ) then
      raise exception 'Resolve pending or accepted sittings before removing an assigned Raiser' using errcode = '23514';
    end if;

    update public.dogs
    set name = btrim(p_name),
        active = coalesce(p_active, true),
        updated_at = now()
    where id = p_dog_id
    returning id into v_dog_id;
    if not found then
      raise exception 'Dog was not found' using errcode = 'P0002';
    end if;
    update public.availability_blocks
    set dog_name = btrim(p_name), updated_at = now()
    where dog_id = v_dog_id;
    if not coalesce(p_active, true) then
      update public.availability_blocks
      set active = false, updated_at = now()
      where dog_id = v_dog_id and active;
    end if;
  end if;

  delete from public.dog_raisers where dog_id = v_dog_id;
  insert into public.dog_raisers (dog_id, user_id)
  select v_dog_id, selected.user_id
  from (
    select distinct ids.user_id
    from unnest(coalesce(p_raiser_user_ids, '{}'::uuid[])) as ids(user_id)
  ) selected;

  return v_dog_id;
end;
$$;
