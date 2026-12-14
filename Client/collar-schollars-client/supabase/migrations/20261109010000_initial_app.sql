create extension if not exists pgcrypto with schema extensions;
create extension if not exists btree_gist with schema extensions;
set search_path = public, extensions, pg_catalog;

create type public.app_role as enum ('master', 'raiser', 'sitter', 'member');
create type public.raiser_card_category as enum ('current', 'alumni');
create type public.sitting_request_status as enum ('pending', 'accepted', 'declined', 'canceled');

create table public.profiles (
  user_id uuid primary key references auth.users (id) on delete cascade,
  email text not null,
  display_name text not null default '',
  role public.app_role not null default 'member',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.profiles enable row level security;

create function public.current_app_role()
returns public.app_role
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select role
  from public.profiles
  where user_id = (select auth.uid())
$$;

revoke all on function public.current_app_role() from public;
grant execute on function public.current_app_role() to anon, authenticated;

create function public.create_profile_for_new_user()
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
    coalesce(new.raw_user_meta_data ->> 'display_name', '')
  );
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.create_profile_for_new_user();

create function public.sync_profile_email()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  update public.profiles
  set email = coalesce(new.email, ''), updated_at = now()
  where user_id = new.id;
  return new;
end;
$$;

create trigger on_auth_user_email_updated
  after update of email on auth.users
  for each row
  when (old.email is distinct from new.email)
  execute function public.sync_profile_email();

create function public.set_profile_role(p_user_id uuid, p_role public.app_role)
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

  update public.profiles
  set role = p_role, updated_at = now()
  where user_id = p_user_id;
end;
$$;

revoke all on function public.set_profile_role(uuid, public.app_role) from public;
grant execute on function public.set_profile_role(uuid, public.app_role) to authenticated;

create policy "Profiles can be read by their owner or a Master"
  on public.profiles for select to authenticated
  using (user_id = (select auth.uid()) or public.current_app_role() = 'master');

grant select on public.profiles to authenticated;

create table public.raiser_cards (
  id uuid primary key default gen_random_uuid(),
  legacy_key text unique,
  raiser_user_id uuid references public.profiles (user_id) on delete set null,
  raisers_name text not null,
  dog_name text not null,
  date_label text not null default '',
  bio text not null default '',
  photo_path text,
  instagram_url text,
  facebook_url text,
  category public.raiser_card_category not null default 'current',
  sort_order integer not null default 0,
  published boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.raiser_cards enable row level security;

create policy "Published raiser cards are public"
  on public.raiser_cards for select to anon, authenticated
  using (published or public.current_app_role() = 'master');

create policy "Masters create raiser cards"
  on public.raiser_cards for insert to authenticated
  with check (public.current_app_role() = 'master');

create policy "Masters update raiser cards"
  on public.raiser_cards for update to authenticated
  using (public.current_app_role() = 'master')
  with check (public.current_app_role() = 'master');

create policy "Masters delete raiser cards"
  on public.raiser_cards for delete to authenticated
  using (public.current_app_role() = 'master');

grant select on public.raiser_cards to anon, authenticated;
grant insert, update, delete on public.raiser_cards to authenticated;

insert into public.raiser_cards
  (legacy_key, raisers_name, dog_name, date_label, bio, instagram_url, facebook_url, category, sort_order)
values
  ('tiki', 'Deni', 'Tiki', 'Began Raising October, 2025', 'Meet Tiki! Raised by Deni, this golden-coated dynamo is defined by her radiant confidence and boundless energy. She approaches every training challenge and new adventure with a fearless, enthusiastic spirit.', 'https://www.instagram.com/tikivtails/', 'https://www.facebook.com/people/Canine-Companions-Collar-Scholars-at-UARK/61557774277922/?_rdr', 'current', 10),
  ('yang', 'Raiden', 'Yang', 'Began Raising January, 2026', 'Meet Raiden and future service dog Yang! Yang is a young, bright girl with boundless energy and a zest for life. Under Raiden''s dedicated guidance, this spirited pup is channeling all that youthful enthusiasm into learning her foundational commands and experiencing new environments.', 'https://www.instagram.com/servicedogbill/', 'https://www.facebook.com/people/Canine-Companions-Collar-Scholars-at-UARK/61557774277922/?_rdr', 'current', 20),
  ('cyrus', 'Megan, Amelia', 'Cyrus', 'Began Raising 2026', 'Meet Megan, Amelia, and future service dog Cyrus! They are building Cyrus''s confidence through foundational training, new experiences, and plenty of care as he grows toward his future as a service dog.', null, 'https://www.facebook.com/people/Canine-Companions-Collar-Scholars-at-UARK/61557774277922/?_rdr', 'current', 30),
  ('koi', 'Caleb & Abby', 'Koi', 'Began Raising May, 2026', 'Meet Koi! Caleb and Abby''s newest future service dog. Koi is currently working hard on mastering foundational skills, exploring new environments, and bringing a lot of joy to their puppy raising journey.', null, 'https://www.facebook.com/people/Canine-Companions-Collar-Scholars-at-UARK/61557774277922/?_rdr', 'current', 40),
  ('nordic', 'Ivy', 'Nordic', 'Began Raising 2026', 'Meet Ivy and future service dog Nordic! Together they are working on foundational skills, exploring new environments, and preparing Nordic for a future of purposeful work.', null, 'https://www.facebook.com/people/Canine-Companions-Collar-Scholars-at-UARK/61557774277922/?_rdr', 'current', 50),
  ('stash', 'Caleb & Abby', 'Stash', 'Matriculated May, 2026', 'Stash embraced life with gusto, whether romping on walks or crunching on ice cubes. After being raised with boundless energy by Caleb and Abby, Stash has officially matriculated and taken the next big step in his professional journey!', 'https://www.instagram.com/stashanddash_/', 'https://www.facebook.com/people/Canine-Companions-Collar-Scholars-at-UARK/61557774277922/?_rdr', 'alumni', 10),
  ('rainbow', 'Lily', 'Rainbow', 'Selected as a Breeder', 'Rainbow was selected as a breeder for Canine Companions, an exciting recognition of her health, temperament, and potential to help shape future generations of service dogs.', 'https://www.instagram.com/impactfulservice/', 'https://www.facebook.com/people/Canine-Companions-Collar-Scholars-at-UARK/61557774277922/?_rdr', 'alumni', 20),
  ('chia', 'Sydney & Whitaker', 'Chia', 'Began Prison Program May, 2025', 'Meet Chia! Co-raised by Sydney and Whitaker, this social butterfly has officially entered professional training. After building her foundational skills in the prison training program, Chia is now taking the next big step.', 'https://www.instagram.com/purposefulpups_/', 'https://www.facebook.com/people/Canine-Companions-Collar-Scholars-at-UARK/61557774277922/?_rdr', 'alumni', 30),
  ('fleur', 'Lily', 'Fleur', 'Matriculated November, 2025', 'Meet Fleur! Raised by Lily, Fleur has successfully matriculated into professional training to refine her advanced skills. This high-energy dog is famous for her intense toy motivation and love of chasing frisbees.', 'https://www.instagram.com/impactfulservice/', 'https://www.facebook.com/people/Canine-Companions-Collar-Scholars-at-UARK/61557774277922/?_rdr', 'alumni', 40),
  ('carina', 'Whitaker', 'Carina', 'Matriculated May, 2025', 'Carina is now training with Pacific Coast Canines, where she is thriving in her preparation to become a detection dog.', 'https://www.instagram.com/purposefulpups_/', 'https://www.facebook.com/people/Canine-Companions-Collar-Scholars-at-UARK/61557774277922/?_rdr', 'alumni', 50),
  ('klancy', 'Lily', 'Klancy', 'Graduated May, 2025', 'We''re incredibly proud to announce that Klancy has now graduated professional training and is making a profound impact, working as a dedicated facility dog in a courthouse.', 'https://www.instagram.com/impactfulservice/', 'https://www.facebook.com/people/Canine-Companions-Collar-Scholars-at-UARK/61557774277922/?_rdr', 'alumni', 60),
  ('ollie', 'Lily', 'Ollie', 'Matriculated August, 2023', 'We''re thrilled to share that Ollie is now a valued breeder for Canine Companions, having already brought two beautiful litters into the world.', 'https://www.instagram.com/impactfulservice/', 'https://www.facebook.com/people/Canine-Companions-Collar-Scholars-at-UARK/61557774277922/?_rdr', 'alumni', 70),
  ('rocket', 'Lily', 'Rocket', 'Matriculated February, 2023', 'Rocket was a truly special dog for our club as our very first Canine Companions pup. He now enjoys life to the fullest as a beloved family pet.', 'https://www.instagram.com/impactfulservice/', 'https://www.facebook.com/people/Canine-Companions-Collar-Scholars-at-UARK/61557774277922/?_rdr', 'alumni', 80);

create table public.availability_blocks (
  id uuid primary key default gen_random_uuid(),
  raiser_user_id uuid not null references public.profiles (user_id) on delete restrict,
  dog_name text not null check (length(btrim(dog_name)) between 1 and 80),
  starts_at timestamptz not null,
  ends_at timestamptz not null,
  high_priority boolean not null default false,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint availability_block_time_order check (starts_at < ends_at),
  constraint availability_block_start_quarter_hour check (mod(extract(epoch from starts_at)::numeric, 900) = 0),
  constraint availability_block_end_quarter_hour check (mod(extract(epoch from ends_at)::numeric, 900) = 0),
  constraint availability_block_minimum_length check (ends_at - starts_at >= interval '30 minutes'),
  constraint availability_blocks_no_raiser_overlap
    exclude using gist (
      raiser_user_id with =,
      tstzrange(starts_at, ends_at, '[)') with &&
    ) where (active)
);

alter table public.availability_blocks enable row level security;

create policy "Sitter roles can read active availability"
  on public.availability_blocks for select to authenticated
  using (
    active
    and public.current_app_role() in ('master', 'raiser', 'sitter')
  );

grant select on public.availability_blocks to authenticated;

create table public.sitting_requests (
  id uuid primary key default gen_random_uuid(),
  block_id uuid not null references public.availability_blocks (id) on delete restrict,
  sitter_user_id uuid not null references public.profiles (user_id) on delete restrict,
  request_start_at timestamptz not null,
  request_end_at timestamptz not null,
  status public.sitting_request_status not null default 'pending',
  decided_by uuid references public.profiles (user_id) on delete set null,
  decided_at timestamptz,
  canceled_by uuid references public.profiles (user_id) on delete set null,
  canceled_at timestamptz,
  created_at timestamptz not null default now(),
  constraint sitting_request_time_order check (request_start_at < request_end_at),
  constraint sitting_request_start_quarter_hour check (mod(extract(epoch from request_start_at)::numeric, 900) = 0),
  constraint sitting_request_end_quarter_hour check (mod(extract(epoch from request_end_at)::numeric, 900) = 0),
  constraint sitting_request_minimum_length check (request_end_at - request_start_at >= interval '30 minutes'),
  constraint sitting_requests_no_block_overlap
    exclude using gist (
      block_id with =,
      tstzrange(request_start_at, request_end_at, '[)') with &&
    ) where (status in ('pending', 'accepted'))
);

alter table public.sitting_requests enable row level security;

create policy "Sitting requests are visible to their parties and Masters"
  on public.sitting_requests for select to authenticated
  using (
    sitter_user_id = (select auth.uid())
    or public.current_app_role() = 'master'
    or exists (
      select 1
      from public.availability_blocks b
      where b.id = block_id and b.raiser_user_id = (select auth.uid())
    )
  );

grant select on public.sitting_requests to authenticated;

create table public.notification_deliveries (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null references public.sitting_requests (id) on delete restrict,
  event text not null check (event in ('request_created', 'request_decided', 'request_canceled')),
  recipient_user_id uuid not null references public.profiles (user_id) on delete restrict,
  sent_at timestamptz not null default now(),
  unique (request_id, event, recipient_user_id)
);

alter table public.notification_deliveries enable row level security;
grant all on public.notification_deliveries to service_role;

create function public.create_availability_block(
  p_dog_name text,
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
begin
  if public.current_app_role() is distinct from 'raiser' then
    raise exception 'Only Raisers can create availability' using errcode = '42501';
  end if;

  if p_dog_name is null or length(btrim(p_dog_name)) not between 1 and 80 then
    raise exception 'Enter a dog name (up to 80 characters)' using errcode = '22023';
  end if;
  if p_starts_at <= now() or p_ends_at <= p_starts_at
     or mod(extract(epoch from p_starts_at)::numeric, 900) <> 0
     or mod(extract(epoch from p_ends_at)::numeric, 900) <> 0
     or p_ends_at - p_starts_at < interval '30 minutes' then
    raise exception 'Availability must be in the future, use 15-minute increments, and last at least 30 minutes' using errcode = '22023';
  end if;

  perform pg_advisory_xact_lock(hashtextextended(auth.uid()::text, 0));
  insert into public.availability_blocks (raiser_user_id, dog_name, starts_at, ends_at, high_priority)
  values (auth.uid(), btrim(p_dog_name), p_starts_at, p_ends_at, coalesce(p_high_priority, false))
  returning id into v_id;
  return v_id;
end;
$$;

create function public.update_availability_block(
  p_block_id uuid,
  p_dog_name text,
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
  if auth.uid() is distinct from v_block.raiser_user_id
     and public.current_app_role() is distinct from 'master' then
    raise exception 'Only the Raiser or a Master can edit this availability' using errcode = '42501';
  end if;
  if exists (
    select 1 from public.sitting_requests
    where block_id = p_block_id and status in ('pending', 'accepted')
  ) then
    raise exception 'Resolve pending or accepted sitting requests before editing availability' using errcode = '23514';
  end if;
  if p_dog_name is null or length(btrim(p_dog_name)) not between 1 and 80
     or p_starts_at <= now() or p_ends_at <= p_starts_at
     or mod(extract(epoch from p_starts_at)::numeric, 900) <> 0
     or mod(extract(epoch from p_ends_at)::numeric, 900) <> 0
     or p_ends_at - p_starts_at < interval '30 minutes' then
    raise exception 'Availability must be in the future, use 15-minute increments, and last at least 30 minutes' using errcode = '22023';
  end if;

  update public.availability_blocks
  set dog_name = btrim(p_dog_name),
      starts_at = p_starts_at,
      ends_at = p_ends_at,
      high_priority = coalesce(p_high_priority, false),
      updated_at = now()
  where id = p_block_id;
end;
$$;

create function public.delete_availability_block(p_block_id uuid)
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
  if auth.uid() is distinct from v_block.raiser_user_id
     and public.current_app_role() is distinct from 'master' then
    raise exception 'Only the Raiser or a Master can delete this availability' using errcode = '42501';
  end if;
  if exists (
    select 1 from public.sitting_requests
    where block_id = p_block_id and status in ('pending', 'accepted')
  ) then
    raise exception 'Resolve pending or accepted sitting requests before deleting availability' using errcode = '23514';
  end if;

  update public.availability_blocks
  set active = false, updated_at = now()
  where id = p_block_id;
end;
$$;

create function public.create_sitting_request(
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
  if v_block.raiser_user_id = auth.uid() then
    raise exception 'You cannot request sitting time from your own availability' using errcode = '42501';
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

create function public.decide_sitting_request(p_request_id uuid, p_decision text)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_request public.sitting_requests%rowtype;
  v_raiser_user_id uuid;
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

  select raiser_user_id into v_raiser_user_id
  from public.availability_blocks
  where id = v_request.block_id
  for update;

  if auth.uid() is distinct from v_raiser_user_id
     and public.current_app_role() is distinct from 'master' then
    raise exception 'Only the Raiser or a Master can decide this request' using errcode = '42501';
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

create function public.cancel_sitting_request(p_request_id uuid)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_request public.sitting_requests%rowtype;
  v_raiser_user_id uuid;
begin
  select * into v_request
  from public.sitting_requests
  where id = p_request_id
  for update;
  if not found then
    raise exception 'Sitting request was not found' using errcode = 'P0002';
  end if;

  select raiser_user_id into v_raiser_user_id
  from public.availability_blocks
  where id = v_request.block_id
  for update;

  if auth.uid() is distinct from v_request.sitter_user_id
     and auth.uid() is distinct from v_raiser_user_id
     and public.current_app_role() is distinct from 'master' then
    raise exception 'Only the sitter, Raiser, or a Master can cancel this request' using errcode = '42501';
  end if;
  if v_request.status not in ('pending', 'accepted') then
    raise exception 'Only pending or accepted requests can be canceled' using errcode = '23514';
  end if;
  if v_request.request_start_at <= now() then
    raise exception 'A sitting request cannot be canceled after its start time' using errcode = '23514';
  end if;

  update public.sitting_requests
  set status = 'canceled', canceled_by = auth.uid(), canceled_at = now()
  where id = p_request_id;
end;
$$;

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
  sitter_name text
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
    coalesce(raiser.display_name, 'Raiser'),
    coalesce(sitter.display_name, 'Sitter')
  from public.sitting_requests sr
  join public.availability_blocks b on b.id = sr.block_id
  join public.profiles raiser on raiser.user_id = b.raiser_user_id
  join public.profiles sitter on sitter.user_id = sr.sitter_user_id
  where public.current_app_role() = 'master'
     or sr.sitter_user_id = (select auth.uid())
     or (b.raiser_user_id = (select auth.uid()) and public.current_app_role() = 'raiser')
  order by sr.request_start_at;
end;
$$;

create function public.get_active_sitting_reservations()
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
    and b.active;
end;
$$;

revoke all on function public.create_availability_block(text, timestamptz, timestamptz, boolean) from public;
revoke all on function public.update_availability_block(uuid, text, timestamptz, timestamptz, boolean) from public;
revoke all on function public.delete_availability_block(uuid) from public;
revoke all on function public.create_sitting_request(uuid, timestamptz, timestamptz) from public;
revoke all on function public.decide_sitting_request(uuid, text) from public;
revoke all on function public.cancel_sitting_request(uuid) from public;
revoke all on function public.get_sitting_requests() from public;
revoke all on function public.get_active_sitting_reservations() from public;
grant execute on function public.create_availability_block(text, timestamptz, timestamptz, boolean) to authenticated;
grant execute on function public.update_availability_block(uuid, text, timestamptz, timestamptz, boolean) to authenticated;
grant execute on function public.delete_availability_block(uuid) to authenticated;
grant execute on function public.create_sitting_request(uuid, timestamptz, timestamptz) to authenticated;
grant execute on function public.decide_sitting_request(uuid, text) to authenticated;
grant execute on function public.cancel_sitting_request(uuid) to authenticated;
grant execute on function public.get_sitting_requests() to authenticated;
grant execute on function public.get_active_sitting_reservations() to authenticated;

create policy "Sitting requests can be inserted only through the request RPC"
  on public.sitting_requests for insert to authenticated
  with check (false);
create policy "Sitting requests cannot be updated directly"
  on public.sitting_requests for update to authenticated
  using (false) with check (false);
create policy "Sitting requests cannot be deleted directly"
  on public.sitting_requests for delete to authenticated
  using (false);

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('raiser-photos', 'raiser-photos', true, 10485760, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update
set public = excluded.public,
    file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

create policy "Raiser photos are publicly readable"
  on storage.objects for select to anon, authenticated
  using (bucket_id = 'raiser-photos');

create policy "Masters can upload raiser photos"
  on storage.objects for insert to authenticated
  with check (bucket_id = 'raiser-photos' and public.current_app_role() = 'master');

create policy "Masters can update raiser photos"
  on storage.objects for update to authenticated
  using (bucket_id = 'raiser-photos' and public.current_app_role() = 'master')
  with check (bucket_id = 'raiser-photos' and public.current_app_role() = 'master');

create policy "Masters can delete raiser photos"
  on storage.objects for delete to authenticated
  using (bucket_id = 'raiser-photos' and public.current_app_role() = 'master');
