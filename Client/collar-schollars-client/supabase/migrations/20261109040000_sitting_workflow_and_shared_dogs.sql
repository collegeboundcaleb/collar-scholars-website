create table public.dogs (
  id uuid primary key default gen_random_uuid(),
  name text not null check (length(btrim(name)) between 1 and 80),
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create unique index dogs_name_lower_unique on public.dogs (lower(name));

insert into public.dogs (name)
select distinct on (lower(btrim(raiser_cards.dog_name))) btrim(raiser_cards.dog_name)
from public.raiser_cards
where category = 'current' and length(btrim(dog_name)) between 1 and 80
order by lower(btrim(raiser_cards.dog_name)), raiser_cards.sort_order
on conflict do nothing;

insert into public.dogs (name)
select distinct on (lower(btrim(availability_blocks.dog_name))) btrim(availability_blocks.dog_name)
from public.availability_blocks
where length(btrim(dog_name)) between 1 and 80
order by lower(btrim(availability_blocks.dog_name)), availability_blocks.created_at
on conflict do nothing;

create table public.dog_raisers (
  dog_id uuid not null references public.dogs (id) on delete cascade,
  user_id uuid not null references public.profiles (user_id) on delete restrict,
  created_at timestamptz not null default now(),
  primary key (dog_id, user_id)
);

insert into public.dog_raisers (dog_id, user_id)
select d.id, rc.raiser_user_id
from public.raiser_cards rc
join public.dogs d on lower(d.name) = lower(btrim(rc.dog_name))
join public.profiles p on p.user_id = rc.raiser_user_id and p.role = 'raiser'
where rc.category = 'current' and rc.raiser_user_id is not null
on conflict do nothing;

alter table public.availability_blocks add column dog_id uuid;

update public.availability_blocks b
set dog_id = d.id
from public.dogs d
where lower(d.name) = lower(btrim(b.dog_name));

alter table public.availability_blocks
  alter column dog_id set not null,
  add constraint availability_blocks_dog_id_fkey
    foreign key (dog_id) references public.dogs (id) on delete restrict;

insert into public.dog_raisers (dog_id, user_id)
select b.dog_id, b.raiser_user_id
from public.availability_blocks b
join public.profiles p on p.user_id = b.raiser_user_id and p.role = 'raiser'
on conflict do nothing;

update public.availability_blocks
set active = false, updated_at = now()
where active and ends_at <= now();

do $$
begin
  if exists (
    select 1
    from public.availability_blocks first_block
    join public.availability_blocks second_block
      on second_block.dog_id = first_block.dog_id
     and second_block.id > first_block.id
     and second_block.active
     and tstzrange(second_block.starts_at, second_block.ends_at, '[)')
         && tstzrange(first_block.starts_at, first_block.ends_at, '[)')
    where first_block.active
  ) then
    raise exception 'Resolve overlapping active availability blocks for the same dog, then rerun this migration';
  end if;
end;
$$;

alter table public.availability_blocks
  drop constraint availability_blocks_no_raiser_overlap;

alter table public.availability_blocks
  add constraint availability_blocks_no_dog_overlap
  exclude using gist (
    dog_id with =,
    tstzrange(starts_at, ends_at, '[)') with &&
  ) where (active);

alter table public.sitting_requests
  add column actual_start_at timestamptz,
  add column actual_end_at timestamptz,
  add column completed_at timestamptz,
  add column completed_by uuid references public.profiles (user_id) on delete restrict,
  add constraint sitting_request_actual_time_order
    check (
      (actual_start_at is null and actual_end_at is null and completed_at is null and completed_by is null)
      or (
        actual_start_at is not null
        and actual_end_at is not null
        and actual_start_at < actual_end_at
        and completed_at is not null
        and completed_by is not null
      )
    ),
  add constraint sitting_request_actual_within_reserved_time
    check (
      actual_start_at is null
      or (
        actual_start_at >= request_start_at
        and actual_end_at <= request_end_at
        and mod(extract(epoch from actual_start_at)::numeric, 900) = 0
        and mod(extract(epoch from actual_end_at)::numeric, 900) = 0
      )
    );

alter table public.sitting_requests
  drop constraint sitting_requests_no_block_overlap;

alter table public.sitting_requests
  add constraint sitting_requests_no_block_overlap
  exclude using gist (
    block_id with =,
    tstzrange(request_start_at, request_end_at, '[)') with &&
  ) where (status in ('pending', 'accepted') and completed_at is null);

alter table public.dogs enable row level security;
alter table public.dog_raisers enable row level security;

create policy "Sitting roles can read active dogs"
  on public.dogs for select to authenticated
  using (
    (active and (select public.current_app_role()) in ('master', 'raiser', 'sitter'))
    or (select public.current_app_role()) = 'master'
  );

create policy "Users can read their dog assignments and Masters can read all"
  on public.dog_raisers for select to authenticated
  using (
    user_id = (select auth.uid())
    or (select public.current_app_role()) = 'master'
  );

drop policy "Sitting requests are visible to their parties and Masters" on public.sitting_requests;
create policy "Sitting requests are visible to their parties and Masters"
  on public.sitting_requests for select to authenticated
  using (
    sitter_user_id = (select auth.uid())
    or (select public.current_app_role()) = 'master'
    or exists (
      select 1
      from public.availability_blocks b
      join public.dog_raisers dr on dr.dog_id = b.dog_id
      where b.id = sitting_requests.block_id and dr.user_id = (select auth.uid())
    )
  );

grant select on public.dogs to authenticated;
grant select on public.dog_raisers to authenticated;

create or replace function public.set_profile_role(p_user_id uuid, p_role public.app_role)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_old_role public.app_role;
begin
  perform pg_advisory_xact_lock(hashtextextended('set_profile_role', 0));

  if public.current_app_role() is distinct from 'master' then
    raise exception 'Only a Master can assign account roles' using errcode = '42501';
  end if;

  select role into v_old_role
  from public.profiles
  where user_id = p_user_id
  for update;
  if not found then
    raise exception 'Account profile not found' using errcode = 'P0002';
  end if;

  if v_old_role = 'master' and p_role <> 'master'
     and (select count(*) from public.profiles where role = 'master') <= 1 then
    raise exception 'The last Master account cannot be demoted' using errcode = '23514';
  end if;
  if p_role <> 'raiser' and exists (
    select 1 from public.dog_raisers where user_id = p_user_id
  ) then
    raise exception 'Remove this account from its dog assignments before changing it from Raiser' using errcode = '23514';
  end if;

  update public.profiles
  set role = p_role, updated_at = now()
  where user_id = p_user_id;
end;
$$;

create function public.save_managed_dog(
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
  if coalesce(p_active, true) and cardinality(coalesce(p_raiser_user_ids, '{}'::uuid[])) = 0 then
    raise exception 'Assign at least one Raiser to an active dog' using errcode = '22023';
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

    if p_dog_id is not null
       and exists (
         select 1
         from public.sitting_requests sr
         join public.availability_blocks b on b.id = sr.block_id
         where b.dog_id = p_dog_id
           and sr.status in ('pending', 'accepted')
           and sr.completed_at is null
       )
       and exists (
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

revoke all on function public.save_managed_dog(uuid, text, boolean, uuid[]) from public;
grant execute on function public.save_managed_dog(uuid, text, boolean, uuid[]) to authenticated;

drop function public.create_availability_block(text, timestamptz, timestamptz, boolean);
drop function public.update_availability_block(uuid, text, timestamptz, timestamptz, boolean);

create function public.create_availability_block(
  p_dog_id uuid,
  p_starts_at timestamptz,
  p_ends_at timestamptz,
  p_high_priority boolean default false
)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_id uuid;
  v_dog_name text;
begin
  if coalesce(public.current_app_role()::text, '') not in ('master', 'raiser') then
    raise exception 'Only assigned Raisers and Masters can post availability' using errcode = '42501';
  end if;

  select name into v_dog_name
  from public.dogs
  where id = p_dog_id and active;
  if not found then
    raise exception 'Choose an active dog' using errcode = 'P0002';
  end if;

  if public.current_app_role() <> 'master'
     and not exists (
       select 1 from public.dog_raisers
       where dog_id = p_dog_id and user_id = (select auth.uid())
     ) then
    raise exception 'You are not assigned to this dog' using errcode = '42501';
  end if;

  if p_starts_at <= now() or p_ends_at <= p_starts_at
     or mod(extract(epoch from p_starts_at)::numeric, 900) <> 0
     or mod(extract(epoch from p_ends_at)::numeric, 900) <> 0
     or p_ends_at - p_starts_at < interval '30 minutes' then
    raise exception 'Availability must be in the future, use 15-minute increments, and last at least 30 minutes' using errcode = '22023';
  end if;

  perform pg_advisory_xact_lock(hashtextextended(p_dog_id::text, 0));
  insert into public.availability_blocks
    (raiser_user_id, dog_id, dog_name, starts_at, ends_at, high_priority)
  values
    (auth.uid(), p_dog_id, v_dog_name, p_starts_at, p_ends_at, coalesce(p_high_priority, false))
  returning id into v_id;
  return v_id;
end;
$$;

create function public.update_availability_block(
  p_block_id uuid,
  p_starts_at timestamptz,
  p_ends_at timestamptz,
  p_high_priority boolean
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_block public.availability_blocks%rowtype;
begin
  select * into v_block
  from public.availability_blocks
  where id = p_block_id and active
  for update;

  if not found then
    raise exception 'Availability was not found' using errcode = 'P0002';
  end if;
  if public.current_app_role() <> 'master'
     and not exists (
       select 1 from public.dog_raisers
       where dog_id = v_block.dog_id and user_id = (select auth.uid())
     ) then
    raise exception 'Only a Raiser assigned to this dog or a Master can edit availability' using errcode = '42501';
  end if;
  if exists (
    select 1 from public.sitting_requests
    where block_id = p_block_id and status in ('pending', 'accepted') and completed_at is null
  ) then
    raise exception 'Resolve pending or accepted sitting requests before editing availability' using errcode = '23514';
  end if;
  if p_starts_at <= now() or p_ends_at <= p_starts_at
     or mod(extract(epoch from p_starts_at)::numeric, 900) <> 0
     or mod(extract(epoch from p_ends_at)::numeric, 900) <> 0
     or p_ends_at - p_starts_at < interval '30 minutes' then
    raise exception 'Availability must be in the future, use 15-minute increments, and last at least 30 minutes' using errcode = '22023';
  end if;

  update public.availability_blocks
  set starts_at = p_starts_at,
      ends_at = p_ends_at,
      high_priority = coalesce(p_high_priority, false),
      updated_at = now()
  where id = p_block_id;
end;
$$;

create or replace function public.delete_availability_block(p_block_id uuid)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_block public.availability_blocks%rowtype;
begin
  select * into v_block
  from public.availability_blocks
  where id = p_block_id and active
  for update;

  if not found then
    raise exception 'Availability was not found' using errcode = 'P0002';
  end if;
  if public.current_app_role() <> 'master'
     and not exists (
       select 1 from public.dog_raisers
       where dog_id = v_block.dog_id and user_id = (select auth.uid())
     ) then
    raise exception 'Only a Raiser assigned to this dog or a Master can delete availability' using errcode = '42501';
  end if;
  if exists (
    select 1 from public.sitting_requests
    where block_id = p_block_id and status in ('pending', 'accepted') and completed_at is null
  ) then
    raise exception 'Resolve pending or accepted sitting requests before deleting availability' using errcode = '23514';
  end if;

  update public.availability_blocks
  set active = false, updated_at = now()
  where id = p_block_id;
end;
$$;

create or replace function public.create_sitting_request(
  p_block_id uuid,
  p_request_start_at timestamptz,
  p_request_end_at timestamptz
)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_block public.availability_blocks%rowtype;
  v_request_id uuid;
begin
  if coalesce(public.current_app_role()::text, '') not in ('master', 'raiser', 'sitter') then
    raise exception 'Only Raisers, Sitters, and Masters can request sitting time' using errcode = '42501';
  end if;

  perform pg_advisory_xact_lock(hashtextextended(auth.uid()::text, 0));

  select * into v_block
  from public.availability_blocks
  where id = p_block_id and active
  for update;

  if not found then
    raise exception 'This availability is no longer open' using errcode = 'P0002';
  end if;
  if exists (
    select 1 from public.dog_raisers
    where dog_id = v_block.dog_id and user_id = (select auth.uid())
  ) then
    raise exception 'A Raiser cannot request sitting time for a dog they are assigned to' using errcode = '42501';
  end if;
  if p_request_start_at < v_block.starts_at or p_request_end_at > v_block.ends_at
     or p_request_start_at <= now()
     or p_request_end_at <= p_request_start_at
     or mod(extract(epoch from p_request_start_at)::numeric, 900) <> 0
     or mod(extract(epoch from p_request_end_at)::numeric, 900) <> 0
     or p_request_end_at - p_request_start_at < interval '30 minutes' then
    raise exception 'Choose at least 30 minutes within the open availability using 15-minute increments' using errcode = '22023';
  end if;

  if exists (
    select 1
    from public.sitting_requests sr
    join public.availability_blocks b on b.id = sr.block_id
    where sr.sitter_user_id = auth.uid()
      and sr.status in ('pending', 'accepted')
      and sr.completed_at is null
      and b.active
      and tstzrange(sr.request_start_at, sr.request_end_at, '[)')
          && tstzrange(p_request_start_at, p_request_end_at, '[)')
  ) then
    raise exception 'You already have a pending request or accepted sitting during that time' using errcode = '23P01';
  end if;

  insert into public.sitting_requests (block_id, sitter_user_id, request_start_at, request_end_at)
  values (p_block_id, auth.uid(), p_request_start_at, p_request_end_at)
  returning id into v_request_id;
  return v_request_id;
end;
$$;

create or replace function public.decide_sitting_request(p_request_id uuid, p_decision text)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_request public.sitting_requests%rowtype;
  v_block public.availability_blocks%rowtype;
begin
  if p_decision is null or p_decision not in ('accepted', 'declined') then
    raise exception 'Decision must be accepted or declined' using errcode = '22023';
  end if;

  select * into v_request
  from public.sitting_requests
  where id = p_request_id
  for update;
  if not found then
    raise exception 'Sitting request was not found' using errcode = 'P0002';
  end if;

  select * into v_block
  from public.availability_blocks
  where id = v_request.block_id
  for update;

  if public.current_app_role() <> 'master'
     and not exists (
       select 1 from public.dog_raisers
       where dog_id = v_block.dog_id and user_id = (select auth.uid())
     ) then
    raise exception 'Only a Raiser assigned to this dog or a Master can decide this request' using errcode = '42501';
  end if;
  if v_request.status <> 'pending' then
    raise exception 'This request has already been resolved' using errcode = '23514';
  end if;
  if p_decision = 'accepted' and v_request.request_start_at <= now() then
    raise exception 'A sitting request cannot be accepted after its start time' using errcode = '23514';
  end if;

  update public.sitting_requests
  set status = p_decision::public.sitting_request_status,
      decided_by = auth.uid(),
      decided_at = now()
  where id = p_request_id;
end;
$$;

create or replace function public.cancel_sitting_request(p_request_id uuid)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_request public.sitting_requests%rowtype;
  v_block public.availability_blocks%rowtype;
begin
  select * into v_request
  from public.sitting_requests
  where id = p_request_id
  for update;
  if not found then
    raise exception 'Sitting request was not found' using errcode = 'P0002';
  end if;

  select * into v_block
  from public.availability_blocks
  where id = v_request.block_id
  for update;

  if auth.uid() is distinct from v_request.sitter_user_id
     and public.current_app_role() <> 'master'
     and not exists (
       select 1 from public.dog_raisers
       where dog_id = v_block.dog_id and user_id = (select auth.uid())
     ) then
    raise exception 'Only the sitter, an assigned Raiser, or a Master can cancel this request' using errcode = '42501';
  end if;
  if v_request.status not in ('pending', 'accepted') or v_request.completed_at is not null then
    raise exception 'Only pending or active accepted requests can be canceled' using errcode = '23514';
  end if;
  if v_request.request_start_at <= now() then
    raise exception 'A sitting request cannot be canceled after its start time' using errcode = '23514';
  end if;

  update public.sitting_requests
  set status = 'canceled', canceled_by = auth.uid(), canceled_at = now()
  where id = p_request_id;
end;
$$;

create function public.complete_sitting_request(
  p_request_id uuid,
  p_actual_start_at timestamptz,
  p_actual_end_at timestamptz
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_request public.sitting_requests%rowtype;
  v_block public.availability_blocks%rowtype;
begin
  select * into v_request
  from public.sitting_requests
  where id = p_request_id
  for update;
  if not found then
    raise exception 'Sitting request was not found' using errcode = 'P0002';
  end if;

  select * into v_block
  from public.availability_blocks
  where id = v_request.block_id;

  if public.current_app_role() <> 'master'
     and not exists (
       select 1 from public.dog_raisers
       where dog_id = v_block.dog_id and user_id = (select auth.uid())
     ) then
    raise exception 'Only a Raiser assigned to this dog or a Master can confirm completion' using errcode = '42501';
  end if;
  if v_request.status <> 'accepted' or v_request.completed_at is not null then
    raise exception 'Only an uncompleted accepted sitting can be completed' using errcode = '23514';
  end if;
  if p_actual_start_at < v_request.request_start_at
     or p_actual_end_at > v_request.request_end_at
     or p_actual_start_at >= p_actual_end_at
     or mod(extract(epoch from p_actual_start_at)::numeric, 900) <> 0
     or mod(extract(epoch from p_actual_end_at)::numeric, 900) <> 0 then
    raise exception 'Actual sitting times must use 15-minute increments and stay within the approved time' using errcode = '22023';
  end if;
  if p_actual_end_at > now() then
    raise exception 'A sitting can only be completed after its actual end time' using errcode = '23514';
  end if;

  update public.sitting_requests
  set actual_start_at = p_actual_start_at,
      actual_end_at = p_actual_end_at,
      completed_at = now(),
      completed_by = auth.uid()
  where id = p_request_id;
end;
$$;

drop function public.get_sitting_requests();

create function public.get_sitting_requests()
returns table (
  id uuid,
  block_id uuid,
  sitter_user_id uuid,
  request_start_at timestamptz,
  request_end_at timestamptz,
  status public.sitting_request_status,
  created_at timestamptz,
  decided_at timestamptz,
  canceled_at timestamptz,
  dog_name text,
  raiser_user_id uuid,
  raiser_name text,
  sitter_name text,
  dog_id uuid,
  raiser_user_ids uuid[],
  raiser_names text,
  actual_start_at timestamptz,
  actual_end_at timestamptz,
  completed_at timestamptz
)
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
begin
  if coalesce(public.current_app_role()::text, '') not in ('master', 'raiser', 'sitter') then
    raise exception 'This account cannot access sitting requests' using errcode = '42501';
  end if;

  return query
  select
    sr.id,
    sr.block_id,
    sr.sitter_user_id,
    sr.request_start_at,
    sr.request_end_at,
    sr.status,
    sr.created_at,
    sr.decided_at,
    sr.canceled_at,
    b.dog_name,
    b.raiser_user_id,
    coalesce(creator.display_name, 'Raiser'),
    coalesce(sitter.display_name, 'Sitter'),
    b.dog_id,
    coalesce(array_agg(distinct dr.user_id) filter (where dr.user_id is not null), '{}'::uuid[]),
    coalesce(string_agg(distinct nullif(assigned.display_name, ''), ', '), 'Raiser'),
    sr.actual_start_at,
    sr.actual_end_at,
    sr.completed_at
  from public.sitting_requests sr
  join public.availability_blocks b on b.id = sr.block_id
  join public.profiles creator on creator.user_id = b.raiser_user_id
  join public.profiles sitter on sitter.user_id = sr.sitter_user_id
  left join public.dog_raisers dr on dr.dog_id = b.dog_id
  left join public.profiles assigned on assigned.user_id = dr.user_id
  where public.current_app_role() = 'master'
     or sr.sitter_user_id = (select auth.uid())
     or (
       public.current_app_role() = 'raiser'
       and exists (
         select 1 from public.dog_raisers mine
         where mine.dog_id = b.dog_id and mine.user_id = (select auth.uid())
       )
     )
  group by
    sr.id, sr.block_id, sr.sitter_user_id, sr.request_start_at, sr.request_end_at,
    sr.status, sr.created_at, sr.decided_at, sr.canceled_at,
    b.dog_name, b.raiser_user_id, creator.display_name, sitter.display_name,
    b.dog_id, sr.actual_start_at, sr.actual_end_at, sr.completed_at
  order by sr.request_start_at;
end;
$$;

create or replace function public.get_active_sitting_reservations()
returns table (
  block_id uuid,
  request_start_at timestamptz,
  request_end_at timestamptz
)
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
begin
  if coalesce(public.current_app_role()::text, '') not in ('master', 'raiser', 'sitter') then
    raise exception 'This account cannot view sitting availability' using errcode = '42501';
  end if;

  return query
  select sr.block_id, sr.request_start_at, sr.request_end_at
  from public.sitting_requests sr
  join public.availability_blocks b on b.id = sr.block_id
  where sr.status in ('pending', 'accepted')
    and sr.completed_at is null
    and b.active;
end;
$$;

alter table public.notification_deliveries
  drop constraint notification_deliveries_event_check,
  add constraint notification_deliveries_event_check
    check (event in ('request_created', 'request_decided', 'request_canceled', 'request_completed'));

revoke all on function public.create_availability_block(uuid, timestamptz, timestamptz, boolean) from public;
revoke all on function public.update_availability_block(uuid, timestamptz, timestamptz, boolean) from public;
revoke all on function public.delete_availability_block(uuid) from public;
revoke all on function public.create_sitting_request(uuid, timestamptz, timestamptz) from public;
revoke all on function public.decide_sitting_request(uuid, text) from public;
revoke all on function public.cancel_sitting_request(uuid) from public;
revoke all on function public.complete_sitting_request(uuid, timestamptz, timestamptz) from public;
revoke all on function public.get_sitting_requests() from public;
revoke all on function public.get_active_sitting_reservations() from public;

grant execute on function public.create_availability_block(uuid, timestamptz, timestamptz, boolean) to authenticated;
grant execute on function public.update_availability_block(uuid, timestamptz, timestamptz, boolean) to authenticated;
grant execute on function public.delete_availability_block(uuid) to authenticated;
grant execute on function public.create_sitting_request(uuid, timestamptz, timestamptz) to authenticated;
grant execute on function public.decide_sitting_request(uuid, text) to authenticated;
grant execute on function public.cancel_sitting_request(uuid) to authenticated;
grant execute on function public.complete_sitting_request(uuid, timestamptz, timestamptz) to authenticated;
grant execute on function public.get_sitting_requests() to authenticated;
grant execute on function public.get_active_sitting_reservations() to authenticated;
