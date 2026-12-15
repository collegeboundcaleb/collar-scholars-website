drop table if exists public.notification_deliveries;
drop function if exists public.set_profile_phone(text);
drop function if exists public.set_member_phone(uuid, text);

alter table public.profiles
  drop constraint if exists profiles_phone_format,
  drop column if exists phone;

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
    where sr.sitter_user_id = (select auth.uid())
      and sr.status in ('pending', 'accepted')
      and sr.completed_at is null
      and b.active
      and tstzrange(sr.request_start_at, sr.request_end_at, '[)')
          && tstzrange(p_request_start_at, p_request_end_at, '[)')
  ) then
    raise exception 'You already have a pending request or accepted sitting during that time' using errcode = '23P01';
  end if;

  insert into public.sitting_requests (block_id, sitter_user_id, request_start_at, request_end_at)
  values (p_block_id, (select auth.uid()), p_request_start_at, p_request_end_at)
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
      decided_by = (select auth.uid()),
      decided_at = now()
  where id = p_request_id;
end;
$$;
