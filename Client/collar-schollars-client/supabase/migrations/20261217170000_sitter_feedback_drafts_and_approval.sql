alter table public.sitter_feedback
  alter column request_id drop not null,
  alter column submitted_at drop not null,
  alter column submitted_at drop default,
  add column feedback_status text,
  add column actual_start_at timestamptz,
  add column actual_end_at timestamptz,
  add column submitted_start_at timestamptz,
  add column submitted_end_at timestamptz,
  add column approved_at timestamptz,
  add column approved_by uuid references public.profiles (user_id) on delete restrict,
  add column raiser_adjustment_reason text,
  add column raiser_adjusted_at timestamptz,
  add column raiser_adjusted_by uuid references public.profiles (user_id) on delete restrict,
  add column created_at timestamptz,
  add column updated_at timestamptz;

update public.sitter_feedback sf
set actual_start_at = coalesce(sr.actual_start_at, sr.request_start_at),
    actual_end_at = coalesce(sr.actual_end_at, sr.request_end_at),
    submitted_start_at = coalesce(sr.actual_start_at, sr.request_start_at),
    submitted_end_at = coalesce(sr.actual_end_at, sr.request_end_at),
    feedback_status = case
      when sr.completed_at is not null then 'approved'
      else 'submitted'
    end,
    approved_at = sr.completed_at,
    approved_by = sr.completed_by,
    created_at = sf.submitted_at,
    updated_at = sf.submitted_at
from public.sitting_requests sr
where sr.id = sf.request_id;

alter table public.sitter_feedback
  alter column feedback_status set default 'draft',
  alter column feedback_status set not null,
  alter column actual_start_at set not null,
  alter column actual_end_at set not null,
  alter column created_at set default now(),
  alter column created_at set not null,
  alter column updated_at set default now(),
  alter column updated_at set not null;

alter table public.sitter_feedback
  drop constraint if exists sitter_feedback_adjustment_notes_check,
  drop constraint if exists sitter_feedback_volunteer_hours_check,
  drop constraint if exists sitter_feedback_children_pets_notes_check,
  drop constraint if exists sitter_feedback_grooming_notes_check,
  drop constraint if exists sitter_feedback_greeting_notes_check,
  drop constraint if exists sitter_feedback_public_confidence_notes_check,
  drop constraint if exists sitter_feedback_doorway_behavior_check,
  drop constraint if exists sitter_feedback_furniture_notes_check,
  drop constraint if exists sitter_feedback_bathroom_notes_check,
  drop constraint if exists sitter_feedback_biggest_issue_check,
  drop constraint if exists sitter_feedback_overall_behavior_check,
  drop constraint if exists sitter_feedback_additional_comments_check,
  add constraint sitter_feedback_status_check
    check (feedback_status in ('draft', 'submitted', 'approved')),
  add constraint sitter_feedback_status_timestamps_check
    check (
      (feedback_status = 'draft' and submitted_at is null and approved_at is null and approved_by is null)
      or (
        feedback_status = 'submitted'
        and submitted_at is not null
        and approved_at is null
        and approved_by is null
      )
      or (
        feedback_status = 'approved'
        and submitted_at is not null
        and approved_at is not null
        and approved_by is not null
      )
    ),
  add constraint sitter_feedback_actual_time_check
    check (
      actual_start_at < actual_end_at
      and mod(extract(epoch from actual_start_at)::numeric, 900) = 0
      and mod(extract(epoch from actual_end_at)::numeric, 900) = 0
      and extract(epoch from (actual_end_at - actual_start_at)) <= 504 * 3600
    ),
  add constraint sitter_feedback_volunteer_hours_check
    check (volunteer_hours > 0 and volunteer_hours <= 504),
  add constraint sitter_feedback_submitted_time_pair_check
    check (
      (submitted_start_at is null and submitted_end_at is null)
      or (submitted_start_at is not null and submitted_end_at is not null)
    ),
  add constraint sitter_feedback_raiser_adjustment_pair_check
    check (
      (raiser_adjusted_at is null and raiser_adjusted_by is null and raiser_adjustment_reason is null)
      or (
        raiser_adjusted_at is not null
        and raiser_adjusted_by is not null
        and length(btrim(coalesce(raiser_adjustment_reason, ''))) between 1 and 1000
      )
    );

alter table public.sitting_requests
  drop constraint if exists sitting_request_actual_within_reserved_time;

create index sitter_feedback_request_idx
  on public.sitter_feedback (request_id)
  where request_id is not null;

create index sitter_feedback_status_updated_idx
  on public.sitter_feedback (feedback_status, updated_at desc);

create or replace function public.validate_sitter_feedback_doorway_behavior()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  if new.feedback_status = 'draft' then
    return new;
  end if;
  if array_ndims(new.doorway_behavior) is distinct from 1
     or array_lower(new.doorway_behavior, 1) is distinct from 1
     or cardinality(new.doorway_behavior) <> 2
     or not coalesce(new.doorway_behavior[1] = any(array['Yes', 'No']::text[]), false)
     or not coalesce(
       new.doorway_behavior[2] = any(array[
         'Yes, they bolted through',
         'No, they did not bolt through'
       ]::text[]),
       false
     ) then
    raise exception 'Choose one answer for waiting and one answer for bolting through' using errcode = '22023';
  end if;
  return new;
end;
$$;

drop trigger if exists validate_sitter_feedback_doorway_behavior on public.sitter_feedback;
create trigger validate_sitter_feedback_doorway_behavior
  before insert or update of doorway_behavior, feedback_status
  on public.sitter_feedback
  for each row
  execute function public.validate_sitter_feedback_doorway_behavior();

drop function if exists public.submit_sitter_feedback(
  uuid, text, numeric, text, text, text, text, text, text[], text, text, text, text, text
);
drop function if exists public.update_sitter_feedback_sitting_details(uuid, date, numeric);
revoke all on function public.complete_sitting_request(uuid, timestamptz, timestamptz)
  from public, anon, authenticated;

create function public.save_sitter_feedback_draft(
  p_feedback_id uuid,
  p_request_id uuid,
  p_dog_id uuid,
  p_sitter_name text,
  p_actual_start_at timestamptz,
  p_actual_end_at timestamptz,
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
  v_feedback_id uuid := p_feedback_id;
  v_feedback public.sitter_feedback%rowtype;
  v_request public.sitting_requests%rowtype;
  v_dog_id uuid := p_dog_id;
  v_hours numeric;
begin
  if auth.uid() is null
     or coalesce(public.current_app_role()::text, '') not in ('raiser', 'sitter') then
    raise exception 'Only a signed-in Sitter can save a feedback draft' using errcode = '42501';
  end if;
  if p_actual_start_at is null
     or p_actual_end_at is null
     or p_actual_start_at >= p_actual_end_at
     or p_actual_start_at > now()
     or mod(extract(epoch from p_actual_start_at)::numeric, 900) <> 0
     or mod(extract(epoch from p_actual_end_at)::numeric, 900) <> 0 then
    raise exception 'Choose valid start and end times in 15-minute increments; the start cannot be in the future'
      using errcode = '22023';
  end if;
  v_hours := round(extract(epoch from (p_actual_end_at - p_actual_start_at)) / 3600, 2);
  if v_hours <= 0 or v_hours > 504 then
    raise exception 'Sitting duration must be greater than 0 and no more than 504 hours' using errcode = '22023';
  end if;

  if p_request_id is not null then
    select * into v_request
    from public.sitting_requests
    where id = p_request_id
    for update;
    if not found
       or v_request.sitter_user_id is distinct from auth.uid()
       or v_request.status <> 'accepted'
       or v_request.completed_at is not null
       or v_request.request_start_at > now() then
      raise exception 'This accepted sitting is not available for a feedback draft' using errcode = '42501';
    end if;
    select b.dog_id into v_dog_id
    from public.availability_blocks b
    where b.id = v_request.block_id;
    if p_dog_id is not null and p_dog_id is distinct from v_dog_id then
      raise exception 'The selected dog does not match this sitting' using errcode = '22023';
    end if;
  elsif not exists (
    select 1 from public.dogs d where d.id = p_dog_id and d.active
  ) then
    raise exception 'Choose a current dog for an unscheduled sitting' using errcode = '22023';
  end if;

  if v_feedback_id is null and p_request_id is not null then
    select sf.id into v_feedback_id
    from public.sitter_feedback sf
    where sf.request_id = p_request_id
    for update;
  end if;

  if v_feedback_id is not null then
    select * into v_feedback
    from public.sitter_feedback
    where id = v_feedback_id
    for update;
    if not found
       or v_feedback.sitter_user_id is distinct from auth.uid()
       or v_feedback.feedback_status <> 'draft'
       or v_feedback.request_id is distinct from p_request_id
       or v_feedback.dog_id is distinct from v_dog_id then
      raise exception 'Only your own saved draft can be edited' using errcode = '42501';
    end if;

    update public.sitter_feedback
    set sitter_name = btrim(p_sitter_name),
        actual_start_at = p_actual_start_at,
        actual_end_at = p_actual_end_at,
        sitting_date = (p_actual_start_at at time zone 'America/Chicago')::date,
        volunteer_hours = v_hours,
        adjustment_notes = btrim(coalesce(p_adjustment_notes, '')),
        children_pets_notes = btrim(coalesce(p_children_pets_notes, '')),
        grooming_notes = btrim(coalesce(p_grooming_notes, '')),
        greeting_notes = btrim(coalesce(p_greeting_notes, '')),
        public_confidence_notes = btrim(coalesce(p_public_confidence_notes, '')),
        doorway_behavior = coalesce(p_doorway_behavior, '{}'::text[]),
        furniture_notes = btrim(coalesce(p_furniture_notes, '')),
        bathroom_notes = btrim(coalesce(p_bathroom_notes, '')),
        biggest_issue = btrim(coalesce(p_biggest_issue, '')),
        overall_behavior = btrim(coalesce(p_overall_behavior, '')),
        additional_comments = btrim(coalesce(p_additional_comments, '')),
        updated_at = now()
    where id = v_feedback_id;
  else
    insert into public.sitter_feedback (
      request_id, dog_id, sitter_user_id, sitter_name, sitting_date, volunteer_hours,
      adjustment_notes, children_pets_notes, grooming_notes, greeting_notes,
      public_confidence_notes, doorway_behavior, furniture_notes, bathroom_notes,
      biggest_issue, overall_behavior, additional_comments, actual_start_at, actual_end_at,
      feedback_status, created_at, updated_at
    )
    values (
      p_request_id, v_dog_id, auth.uid(), btrim(p_sitter_name),
      (p_actual_start_at at time zone 'America/Chicago')::date, v_hours,
      btrim(coalesce(p_adjustment_notes, '')),
      btrim(coalesce(p_children_pets_notes, '')),
      btrim(coalesce(p_grooming_notes, '')),
      btrim(coalesce(p_greeting_notes, '')),
      btrim(coalesce(p_public_confidence_notes, '')),
      coalesce(p_doorway_behavior, '{}'::text[]),
      btrim(coalesce(p_furniture_notes, '')),
      btrim(coalesce(p_bathroom_notes, '')),
      btrim(coalesce(p_biggest_issue, '')),
      btrim(coalesce(p_overall_behavior, '')),
      btrim(coalesce(p_additional_comments, '')),
      p_actual_start_at, p_actual_end_at, 'draft', now(), now()
    )
    returning id into v_feedback_id;
  end if;

  return v_feedback_id;
end;
$$;

create function public.submit_sitter_feedback_draft(p_feedback_id uuid)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_feedback public.sitter_feedback%rowtype;
  v_request public.sitting_requests%rowtype;
begin
  if auth.uid() is null
     or coalesce(public.current_app_role()::text, '') not in ('raiser', 'sitter') then
    raise exception 'Only a signed-in Sitter can submit feedback' using errcode = '42501';
  end if;
  select * into v_feedback
  from public.sitter_feedback
  where id = p_feedback_id
  for update;
  if not found
     or v_feedback.sitter_user_id is distinct from auth.uid()
     or v_feedback.feedback_status <> 'draft' then
    raise exception 'Only your own saved draft can be submitted' using errcode = '42501';
  end if;
  if v_feedback.request_id is not null then
    select * into v_request
    from public.sitting_requests
    where id = v_feedback.request_id
    for update;
    if not found
       or v_request.status <> 'accepted'
       or v_request.completed_at is not null
       or v_request.request_start_at > now() then
      raise exception 'This sitting is no longer available for submission' using errcode = '23514';
    end if;
  end if;
  if v_feedback.actual_end_at > now() then
    raise exception 'Submit feedback after the actual sitting end time' using errcode = '23514';
  end if;
  if length(btrim(v_feedback.sitter_name)) not between 1 and 120
     or length(btrim(v_feedback.adjustment_notes)) not between 1 and 4000
     or length(btrim(v_feedback.children_pets_notes)) not between 1 and 4000
     or length(btrim(v_feedback.grooming_notes)) not between 1 and 4000
     or length(btrim(v_feedback.greeting_notes)) not between 1 and 4000
     or length(btrim(v_feedback.public_confidence_notes)) not between 1 and 4000
     or length(btrim(v_feedback.furniture_notes)) not between 1 and 4000
     or length(btrim(v_feedback.bathroom_notes)) not between 1 and 4000
     or length(btrim(v_feedback.biggest_issue)) not between 1 and 4000
     or length(btrim(v_feedback.overall_behavior)) not between 1 and 4000
     or length(btrim(v_feedback.additional_comments)) not between 1 and 4000 then
    raise exception 'Complete every required feedback field before submitting' using errcode = '22023';
  end if;

  update public.sitter_feedback
  set feedback_status = 'submitted',
      submitted_at = now(),
      submitted_start_at = actual_start_at,
      submitted_end_at = actual_end_at,
      updated_at = now()
  where id = p_feedback_id;
end;
$$;

create function public.approve_sitter_feedback(
  p_feedback_id uuid,
  p_actual_start_at timestamptz,
  p_actual_end_at timestamptz,
  p_adjustment_reason text default null
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_feedback public.sitter_feedback%rowtype;
  v_role text := public.current_app_role()::text;
  v_changed boolean;
  v_hours numeric;
begin
  if auth.uid() is null or v_role not in ('master', 'raiser') then
    raise exception 'Only a Master or assigned Raiser can approve sitter feedback' using errcode = '42501';
  end if;
  select * into v_feedback
  from public.sitter_feedback
  where id = p_feedback_id
  for update;
  if not found or v_feedback.feedback_status <> 'submitted' then
    raise exception 'Only submitted feedback can be approved' using errcode = '23514';
  end if;
  if v_role = 'raiser' and not exists (
    select 1 from public.dog_raisers dr
    where dr.dog_id = v_feedback.dog_id and dr.user_id = auth.uid()
  ) then
    raise exception 'You are not assigned to this dog' using errcode = '42501';
  end if;
  if p_actual_start_at is null
     or p_actual_end_at is null
     or p_actual_start_at >= p_actual_end_at
     or p_actual_start_at > now()
     or p_actual_end_at > now()
     or mod(extract(epoch from p_actual_start_at)::numeric, 900) <> 0
     or mod(extract(epoch from p_actual_end_at)::numeric, 900) <> 0 then
    raise exception 'Approved sitting times must be valid, ended, and in 15-minute increments'
      using errcode = '22023';
  end if;
  v_hours := round(extract(epoch from (p_actual_end_at - p_actual_start_at)) / 3600, 2);
  if v_hours <= 0 or v_hours > 504 then
    raise exception 'Sitting duration must be greater than 0 and no more than 504 hours' using errcode = '22023';
  end if;
  v_changed := p_actual_start_at is distinct from v_feedback.actual_start_at
    or p_actual_end_at is distinct from v_feedback.actual_end_at;
  if v_role = 'raiser' and v_changed
     and length(btrim(coalesce(p_adjustment_reason, ''))) not between 1 and 1000 then
    raise exception 'Explain the Raiser time adjustment before approving' using errcode = '22023';
  end if;
  if v_feedback.request_id is not null and not exists (
    select 1 from public.sitting_requests sr
    where sr.id = v_feedback.request_id
      and sr.status = 'accepted'
      and sr.completed_at is null
  ) then
    raise exception 'The linked sitting is no longer awaiting approval' using errcode = '23514';
  end if;

  update public.sitter_feedback
  set actual_start_at = p_actual_start_at,
      actual_end_at = p_actual_end_at,
      sitting_date = (p_actual_start_at at time zone 'America/Chicago')::date,
      volunteer_hours = v_hours,
      feedback_status = 'approved',
      approved_at = now(),
      approved_by = auth.uid(),
      raiser_adjustment_reason = case
        when v_role = 'raiser' and v_changed then btrim(p_adjustment_reason)
        else null
      end,
      raiser_adjusted_at = case when v_role = 'raiser' and v_changed then now() else null end,
      raiser_adjusted_by = case when v_role = 'raiser' and v_changed then auth.uid() else null end,
      updated_at = now()
  where id = p_feedback_id;

  if v_feedback.request_id is not null then
    update public.sitting_requests
    set actual_start_at = p_actual_start_at,
        actual_end_at = p_actual_end_at,
        completed_at = now(),
        completed_by = auth.uid()
    where id = v_feedback.request_id
      and status = 'accepted'
      and completed_at is null;
    if not found then
      raise exception 'The linked sitting is no longer awaiting approval' using errcode = '23514';
    end if;
  end if;
end;
$$;

create function public.update_sitter_feedback_time_master(
  p_feedback_id uuid,
  p_actual_start_at timestamptz,
  p_actual_end_at timestamptz
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_feedback public.sitter_feedback%rowtype;
  v_hours numeric;
begin
  if public.current_app_role() is distinct from 'master' then
    raise exception 'Only a Master can edit approved sitting times' using errcode = '42501';
  end if;
  select * into v_feedback
  from public.sitter_feedback
  where id = p_feedback_id
  for update;
  if not found or v_feedback.feedback_status <> 'approved' then
    raise exception 'Only approved sitter feedback can be edited' using errcode = '23514';
  end if;
  if p_actual_start_at is null
     or p_actual_end_at is null
     or p_actual_start_at >= p_actual_end_at
     or p_actual_start_at > now()
     or p_actual_end_at > now()
     or mod(extract(epoch from p_actual_start_at)::numeric, 900) <> 0
     or mod(extract(epoch from p_actual_end_at)::numeric, 900) <> 0 then
    raise exception 'Sitting times must be valid, ended, and in 15-minute increments'
      using errcode = '22023';
  end if;
  v_hours := round(extract(epoch from (p_actual_end_at - p_actual_start_at)) / 3600, 2);
  if v_hours <= 0 or v_hours > 504 then
    raise exception 'Sitting duration must be greater than 0 and no more than 504 hours' using errcode = '22023';
  end if;

  update public.sitter_feedback
  set actual_start_at = p_actual_start_at,
      actual_end_at = p_actual_end_at,
      sitting_date = (p_actual_start_at at time zone 'America/Chicago')::date,
      volunteer_hours = v_hours,
      updated_at = now()
  where id = p_feedback_id;
  if v_feedback.request_id is not null then
    update public.sitting_requests
    set actual_start_at = p_actual_start_at,
        actual_end_at = p_actual_end_at
    where id = v_feedback.request_id
      and completed_at is not null;
  end if;
end;
$$;

drop function if exists public.list_sitter_feedback(uuid);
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
  submitted_at timestamptz,
  feedback_status text,
  actual_start_at timestamptz,
  actual_end_at timestamptz,
  submitted_start_at timestamptz,
  submitted_end_at timestamptz,
  raiser_adjustment_reason text,
  raiser_adjusted_at timestamptz,
  raiser_adjusted_by_name text,
  approved_at timestamptz,
  approved_by_name text,
  created_at timestamptz,
  updated_at timestamptz,
  sitter_email text,
  sitter_phone text
)
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
  v_role text := public.current_app_role()::text;
begin
  if coalesce(v_role, '') not in ('master', 'raiser', 'sitter') then
    raise exception 'This account cannot browse sitter feedback' using errcode = '42501';
  end if;
  if v_role = 'raiser'
     and p_dog_id is not null
     and not exists (
       select 1 from public.dog_raisers dr
       where dr.dog_id = p_dog_id and dr.user_id = auth.uid()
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
    sf.submitted_at,
    sf.feedback_status,
    sf.actual_start_at,
    sf.actual_end_at,
    sf.submitted_start_at,
    sf.submitted_end_at,
    sf.raiser_adjustment_reason,
    sf.raiser_adjusted_at,
    raiser.display_name,
    sf.approved_at,
    approver.display_name,
    sf.created_at,
    sf.updated_at,
    case when v_role = 'master' then sitter_profile.email else null end,
    case when v_role = 'master' then sitter_profile.phone else null end
  from public.sitter_feedback sf
  join public.dogs d on d.id = sf.dog_id
  left join public.profiles raiser on raiser.user_id = sf.raiser_adjusted_by
  left join public.profiles approver on approver.user_id = sf.approved_by
  left join public.profiles sitter_profile on sitter_profile.user_id = sf.sitter_user_id
  where (p_dog_id is null or sf.dog_id = p_dog_id)
    and (
      v_role = 'master'
      or (v_role = 'sitter' and sf.sitter_user_id = auth.uid())
      or (
        v_role = 'raiser'
        and sf.feedback_status <> 'draft'
        and exists (
          select 1 from public.dog_raisers dr
          where dr.dog_id = sf.dog_id and dr.user_id = auth.uid()
        )
      )
    )
  order by sf.sitting_date desc, coalesce(sf.submitted_at, sf.updated_at) desc;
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
  canceled_by_name text,
  sitter_email text,
  sitter_phone text,
  raiser_contacts jsonb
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
    cancellation_maker.display_name,
    case
      when sr.status = 'accepted'
       and (
         public.current_app_role() = 'master'
         or exists (
           select 1 from public.dog_raisers party
           where party.dog_id = b.dog_id and party.user_id = auth.uid()
         )
       )
      then max(sitter.email)
      else null
    end,
    case
      when sr.status = 'accepted'
       and (
         public.current_app_role() = 'master'
         or exists (
           select 1 from public.dog_raisers party
           where party.dog_id = b.dog_id and party.user_id = auth.uid()
         )
       )
      then max(sitter.phone)
      else null
    end,
    case
      when sr.status = 'accepted' and sr.sitter_user_id = auth.uid()
      then coalesce(
        jsonb_agg(distinct jsonb_build_object(
          'user_id', assigned.user_id,
          'name', coalesce(nullif(assigned.display_name, ''), 'Raiser'),
          'email', assigned.email,
          'phone', assigned.phone
        )) filter (where assigned.user_id is not null),
        '[]'::jsonb
      )
      else '[]'::jsonb
    end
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
     or sr.sitter_user_id = auth.uid()
     or (
       public.current_app_role() = 'raiser'
       and exists (
         select 1 from public.dog_raisers mine
         where mine.dog_id = b.dog_id and mine.user_id = auth.uid()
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

revoke all on function public.save_sitter_feedback_draft(
  uuid, uuid, uuid, text, timestamptz, timestamptz, text, text, text, text, text, text[],
  text, text, text, text, text
) from public, anon;
revoke all on function public.submit_sitter_feedback_draft(uuid) from public, anon;
revoke all on function public.approve_sitter_feedback(uuid, timestamptz, timestamptz, text)
  from public, anon;
revoke all on function public.update_sitter_feedback_time_master(uuid, timestamptz, timestamptz)
  from public, anon;
revoke all on function public.list_sitter_feedback(uuid) from public, anon;
revoke all on function public.get_sitting_requests() from public, anon;
grant execute on function public.save_sitter_feedback_draft(
  uuid, uuid, uuid, text, timestamptz, timestamptz, text, text, text, text, text, text[],
  text, text, text, text, text
) to authenticated;
grant execute on function public.submit_sitter_feedback_draft(uuid) to authenticated;
grant execute on function public.approve_sitter_feedback(uuid, timestamptz, timestamptz, text)
  to authenticated;
grant execute on function public.update_sitter_feedback_time_master(uuid, timestamptz, timestamptz)
  to authenticated;
grant execute on function public.list_sitter_feedback(uuid) to authenticated;
grant execute on function public.get_sitting_requests() to authenticated;
