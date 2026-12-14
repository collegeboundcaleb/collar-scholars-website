create table public.protected_master_accounts (
  user_id uuid primary key references public.profiles (user_id) on delete restrict
);

insert into public.protected_master_accounts (user_id)
select user_id
from public.profiles
where lower(email) = 'sponsor.collarscholarsuark@gmail.com'
on conflict do nothing;

alter table public.protected_master_accounts enable row level security;
revoke all on public.protected_master_accounts from public, anon, authenticated;

create or replace function public.protect_primary_master_role()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  if lower(old.email) = 'sponsor.collarscholarsuark@gmail.com'
     or lower(new.email) = 'sponsor.collarscholarsuark@gmail.com' then
    insert into public.protected_master_accounts (user_id)
    values (new.user_id)
    on conflict do nothing;
  end if;
  if exists (
    select 1
    from public.protected_master_accounts
    where user_id = new.user_id
  ) and new.role <> 'master' then
    raise exception 'The primary sponsor account must remain a Master' using errcode = '23514';
  end if;
  return new;
end;
$$;

create trigger protect_primary_master_role
  before update of email, role on public.profiles
  for each row execute function public.protect_primary_master_role();

update public.profiles
set role = 'master', updated_at = now()
where lower(email) = 'sponsor.collarscholarsuark@gmail.com'
  and role <> 'master';

create or replace function public.set_profile_role(p_user_id uuid, p_role public.app_role)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_old_role public.app_role;
  v_email text;
  v_is_protected boolean;
begin
  perform pg_advisory_xact_lock(hashtextextended('set_profile_role', 0));

  if public.current_app_role() is distinct from 'master' then
    raise exception 'Only a Master can assign account roles' using errcode = '42501';
  end if;

  select role, email into v_old_role, v_email
  from public.profiles
  where user_id = p_user_id
  for update;
  if not found then
    raise exception 'Account profile not found' using errcode = 'P0002';
  end if;
  if lower(v_email) = 'sponsor.collarscholarsuark@gmail.com'
     and p_role <> 'master' then
    raise exception 'The primary sponsor account must remain a Master' using errcode = '23514';
  end if;
  select exists (
    select 1 from public.protected_master_accounts where user_id = p_user_id
  ) into v_is_protected;
  if v_is_protected and p_role <> 'master' then
    raise exception 'The primary sponsor account must remain a Master' using errcode = '23514';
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

create table public.sitter_feedback (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null unique references public.sitting_requests (id) on delete restrict,
  dog_id uuid not null references public.dogs (id) on delete restrict,
  sitter_user_id uuid not null references public.profiles (user_id) on delete restrict,
  sitter_name text not null check (length(btrim(sitter_name)) between 1 and 120),
  sitting_date date not null,
  volunteer_hours numeric(6, 2) not null check (volunteer_hours > 0 and volunteer_hours <= 168),
  adjustment_notes text not null check (length(btrim(adjustment_notes)) between 1 and 4000),
  children_pets_notes text not null check (length(btrim(children_pets_notes)) between 1 and 4000),
  grooming_notes text not null check (length(btrim(grooming_notes)) between 1 and 4000),
  greeting_notes text not null check (length(btrim(greeting_notes)) between 1 and 4000),
  public_confidence_notes text not null check (length(btrim(public_confidence_notes)) between 1 and 4000),
  doorway_behavior text[] not null check (
    cardinality(doorway_behavior) between 1 and 2
    and doorway_behavior <@ array[
      'Yes',
      'No',
      'Yes, they bolted through',
      'No, they did not bolt through'
    ]::text[]
  ),
  furniture_notes text not null check (length(btrim(furniture_notes)) between 1 and 4000),
  bathroom_notes text not null check (length(btrim(bathroom_notes)) between 1 and 4000),
  biggest_issue text not null check (length(btrim(biggest_issue)) between 1 and 4000),
  overall_behavior text not null check (length(btrim(overall_behavior)) between 1 and 4000),
  additional_comments text not null check (length(btrim(additional_comments)) between 1 and 4000),
  submitted_at timestamptz not null default now()
);

create index sitter_feedback_dog_submitted_idx
  on public.sitter_feedback (dog_id, submitted_at desc);

drop policy "Sitting roles can read active dogs" on public.dogs;
create policy "Sitting roles can read active dogs and assigned inactive dogs"
  on public.dogs for select to authenticated
  using (
    (active and (select public.current_app_role()) in ('master', 'raiser', 'sitter'))
    or (select public.current_app_role()) = 'master'
    or exists (
      select 1 from public.dog_raisers dr
      where dr.dog_id = dogs.id and dr.user_id = (select auth.uid())
    )
  );

create function public.sync_raiser_card_dog_name()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  update public.raiser_cards
  set dog_name = new.name, updated_at = now()
  where lower(btrim(dog_name)) = lower(btrim(old.name));
  return new;
end;
$$;

create trigger sync_raiser_card_dog_name
  after update of name on public.dogs
  for each row
  when (old.name is distinct from new.name)
  execute function public.sync_raiser_card_dog_name();

alter table public.sitter_feedback enable row level security;

create policy "Sitters Raisers and Masters can read relevant feedback"
  on public.sitter_feedback for select to authenticated
  using (
    sitter_user_id = (select auth.uid())
    or (select public.current_app_role()) = 'master'
    or (
      (select public.current_app_role()) = 'raiser'
      and exists (
        select 1 from public.dog_raisers dr
        where dr.dog_id = sitter_feedback.dog_id
          and dr.user_id = (select auth.uid())
      )
    )
  );

grant select on public.sitter_feedback to authenticated;

create function public.submit_sitter_feedback(
  p_request_id uuid,
  p_sitter_name text,
  p_volunteer_hours numeric,
  p_adjustment_notes text,
  p_children_pets_notes text,
  p_grooming_notes text,
  p_greeting_notes text,
  p_public_confidence_notes text,
  p_doorway_behavior text[],
  p_furniture_notes text,
  p_bathroom_notes text,
  p_biggest_issue text,
  p_overall_behavior text,
  p_additional_comments text
)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_request public.sitting_requests%rowtype;
  v_dog_id uuid;
  v_feedback_id uuid;
begin
  if coalesce(public.current_app_role()::text, '') not in ('raiser', 'sitter') then
    raise exception 'Only the sitter can submit feedback for a sitting' using errcode = '42501';
  end if;

  select sr.*
  into v_request
  from public.sitting_requests sr
  where sr.id = p_request_id
  for update of sr;

  if not found or v_request.sitter_user_id is distinct from (select auth.uid()) then
    raise exception 'Sitting request not found for this account' using errcode = '42501';
  end if;
  select b.dog_id
  into v_dog_id
  from public.availability_blocks b
  where b.id = v_request.block_id;

  if v_request.status <> 'accepted'
     or coalesce(v_request.actual_end_at, v_request.request_end_at) > now() then
    raise exception 'Feedback can be submitted after an accepted sitting has ended' using errcode = '23514';
  end if;
  if p_volunteer_hours is null or p_volunteer_hours <= 0 or p_volunteer_hours > 168 then
    raise exception 'Enter volunteer hours between 0 and 168' using errcode = '22023';
  end if;

  insert into public.sitter_feedback (
    request_id,
    dog_id,
    sitter_user_id,
    sitter_name,
    sitting_date,
    volunteer_hours,
    adjustment_notes,
    children_pets_notes,
    grooming_notes,
    greeting_notes,
    public_confidence_notes,
    doorway_behavior,
    furniture_notes,
    bathroom_notes,
    biggest_issue,
    overall_behavior,
    additional_comments
  )
  values (
    p_request_id,
    v_dog_id,
    (select auth.uid()),
    btrim(p_sitter_name),
    (v_request.request_start_at at time zone 'America/Chicago')::date,
    p_volunteer_hours,
    btrim(p_adjustment_notes),
    btrim(p_children_pets_notes),
    btrim(p_grooming_notes),
    btrim(p_greeting_notes),
    btrim(p_public_confidence_notes),
    p_doorway_behavior,
    btrim(p_furniture_notes),
    btrim(p_bathroom_notes),
    btrim(p_biggest_issue),
    btrim(p_overall_behavior),
    btrim(p_additional_comments)
  )
  returning id into v_feedback_id;

  return v_feedback_id;
end;
$$;

create function public.list_sitter_feedback(p_dog_id uuid default null)
returns table (
  id uuid,
  request_id uuid,
  dog_id uuid,
  dog_name text,
  sitter_user_id uuid,
  sitter_name text,
  sitting_date date,
  volunteer_hours numeric,
  adjustment_notes text,
  children_pets_notes text,
  grooming_notes text,
  greeting_notes text,
  public_confidence_notes text,
  doorway_behavior text[],
  furniture_notes text,
  bathroom_notes text,
  biggest_issue text,
  overall_behavior text,
  additional_comments text,
  submitted_at timestamptz
)
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
begin
  if coalesce(public.current_app_role()::text, '') not in ('master', 'raiser') then
    raise exception 'Only Masters and Raisers can browse dog feedback' using errcode = '42501';
  end if;
  if public.current_app_role() = 'raiser'
     and p_dog_id is not null
     and not exists (
       select 1 from public.dog_raisers dr
       where dr.dog_id = p_dog_id and dr.user_id = (select auth.uid())
     ) then
    raise exception 'You are not assigned to this dog' using errcode = '42501';
  end if;

  return query
  select
    sf.id,
    sf.request_id,
    sf.dog_id,
    d.name,
    sf.sitter_user_id,
    sf.sitter_name,
    sf.sitting_date,
    sf.volunteer_hours,
    sf.adjustment_notes,
    sf.children_pets_notes,
    sf.grooming_notes,
    sf.greeting_notes,
    sf.public_confidence_notes,
    sf.doorway_behavior,
    sf.furniture_notes,
    sf.bathroom_notes,
    sf.biggest_issue,
    sf.overall_behavior,
    sf.additional_comments,
    sf.submitted_at
  from public.sitter_feedback sf
  join public.dogs d on d.id = sf.dog_id
  where (p_dog_id is null or sf.dog_id = p_dog_id)
    and (
      public.current_app_role() = 'master'
      or exists (
        select 1 from public.dog_raisers dr
        where dr.dog_id = sf.dog_id and dr.user_id = (select auth.uid())
      )
    )
  order by sf.sitting_date desc, sf.submitted_at desc;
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
  completed_at timestamptz,
  decided_by uuid,
  completed_by uuid,
  canceled_by uuid,
  decided_by_name text,
  completed_by_name text,
  canceled_by_name text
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
    sr.completed_at,
    sr.decided_by,
    sr.completed_by,
    sr.canceled_by,
    decision_maker.display_name,
    completion_maker.display_name,
    cancellation_maker.display_name
  from public.sitting_requests sr
  join public.availability_blocks b on b.id = sr.block_id
  join public.profiles creator on creator.user_id = b.raiser_user_id
  join public.profiles sitter on sitter.user_id = sr.sitter_user_id
  left join public.dog_raisers dr on dr.dog_id = b.dog_id
  left join public.profiles assigned on assigned.user_id = dr.user_id
  left join public.profiles decision_maker on decision_maker.user_id = sr.decided_by
  left join public.profiles completion_maker on completion_maker.user_id = sr.completed_by
  left join public.profiles cancellation_maker on cancellation_maker.user_id = sr.canceled_by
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
    b.dog_id, sr.actual_start_at, sr.actual_end_at, sr.completed_at,
    sr.decided_by, sr.completed_by, sr.canceled_by,
    decision_maker.display_name, completion_maker.display_name, cancellation_maker.display_name
  order by sr.request_start_at desc;
end;
$$;

alter table public.notification_deliveries
  drop constraint notification_deliveries_event_check,
  add constraint notification_deliveries_event_check
    check (event in (
      'request_created',
      'request_decided',
      'request_canceled',
      'request_completed',
      'sitter_feedback_submitted'
    ));

drop policy "Masters update raiser cards" on public.raiser_cards;
create policy "Masters update raiser cards"
  on public.raiser_cards for update to authenticated
  using (public.current_app_role() = 'master')
  with check (public.current_app_role() = 'master');

create policy "Assigned Raisers can read their dog cards"
  on public.raiser_cards for select to authenticated
  using (
    category = 'current'
    and exists (
      select 1
      from public.dogs d
      join public.dog_raisers dr on dr.dog_id = d.id
      where lower(btrim(d.name)) = lower(btrim(raiser_cards.dog_name))
        and dr.user_id = (select auth.uid())
    )
  );

create policy "Assigned Raisers can update their dog cards"
  on public.raiser_cards for update to authenticated
  using (
    public.current_app_role() = 'raiser'
    and category = 'current'
    and exists (
      select 1
      from public.dogs d
      join public.dog_raisers dr on dr.dog_id = d.id
      where lower(btrim(d.name)) = lower(btrim(raiser_cards.dog_name))
        and dr.user_id = (select auth.uid())
    )
  )
  with check (
    public.current_app_role() = 'raiser'
    and category = 'current'
    and exists (
      select 1
      from public.dogs d
      join public.dog_raisers dr on dr.dog_id = d.id
      where lower(btrim(d.name)) = lower(btrim(raiser_cards.dog_name))
        and dr.user_id = (select auth.uid())
    )
  );

revoke all on function public.submit_sitter_feedback(
  uuid, text, numeric, text, text, text, text, text, text[], text, text, text, text, text
) from public;
revoke all on function public.list_sitter_feedback(uuid) from public;
grant execute on function public.submit_sitter_feedback(
  uuid, text, numeric, text, text, text, text, text, text[], text, text, text, text, text
) to authenticated;
grant execute on function public.list_sitter_feedback(uuid) to authenticated;
revoke all on function public.get_sitting_requests() from public;
grant execute on function public.get_sitting_requests() to authenticated;
