alter table public.profiles
  add column phone text not null default '';

alter table public.profiles
  add constraint profiles_phone_format
  check (
    phone = ''
    or (
      phone = btrim(phone)
      and phone ~ '^[+0-9(). -]+$'
      and length(regexp_replace(phone, '[^0-9]', '', 'g')) between 7 and 15
    )
  );

alter table public.raiser_cards
  add constraint raiser_cards_bio_max_length
  check (char_length(bio) <= 600);

create or replace function public.create_profile_for_new_user()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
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
    coalesce(nullif(btrim(new.raw_user_meta_data ->> 'phone'), ''), '')
  )
  on conflict (user_id) do nothing;
  return new;
end;
$$;

create function public.set_profile_phone(p_phone text)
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
  if v_phone !~ '^[+0-9(). -]+$'
     or length(regexp_replace(v_phone, '[^0-9]', '', 'g')) not between 7 and 15 then
    raise exception 'Enter a valid phone number with 7 to 15 digits' using errcode = '22023';
  end if;

  update public.profiles
  set phone = v_phone, updated_at = now()
  where user_id = (select auth.uid());
  if not found then
    raise exception 'Account profile not found' using errcode = 'P0002';
  end if;
end;
$$;

revoke all on function public.set_profile_phone(text) from public;
grant execute on function public.set_profile_phone(text) to authenticated;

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
  if not exists (
    select 1 from public.profiles
    where user_id = (select auth.uid()) and phone <> ''
  ) then
    raise exception 'Add a phone number in your Portal profile before requesting a sitting' using errcode = '23514';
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
  v_contact_user_id uuid;
  v_contact_phone text;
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
  if p_decision = 'accepted' then
    v_contact_user_id := case
      when public.current_app_role() = 'master' then v_block.raiser_user_id
      else (select auth.uid())
    end;
    select phone into v_contact_phone
    from public.profiles
    where user_id = v_contact_user_id;
    if coalesce(v_contact_phone, '') = '' then
      raise exception 'The Raiser contact must add a phone number in the Portal before accepting' using errcode = '23514';
    end if;
  end if;

  update public.sitting_requests
  set status = p_decision::public.sitting_request_status,
      decided_by = (select auth.uid()),
      decided_at = now()
  where id = p_request_id;
end;
$$;
