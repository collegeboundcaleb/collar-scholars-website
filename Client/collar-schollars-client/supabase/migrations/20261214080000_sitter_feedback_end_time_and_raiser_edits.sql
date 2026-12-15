create or replace function public.submit_sitter_feedback(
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
  v_volunteer_hours numeric;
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

  v_volunteer_hours := round(
    extract(epoch from (v_request.request_end_at - v_request.request_start_at)) / 3600,
    2
  );
  if v_volunteer_hours <= 0 or v_volunteer_hours > 504 then
    raise exception 'Sitting duration must be greater than 0 and no more than 504 hours' using errcode = '22023';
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
    v_volunteer_hours,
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

create or replace function public.update_sitter_feedback_sitting_details(
  p_feedback_id uuid,
  p_sitting_date date,
  p_volunteer_hours numeric
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  if coalesce(public.current_app_role()::text, '') not in ('master', 'raiser') then
    raise exception 'Only a Master or Raiser can edit sitting feedback details' using errcode = '42501';
  end if;
  if p_sitting_date is null then
    raise exception 'A sitting start date is required' using errcode = '22023';
  end if;
  if p_volunteer_hours is null
     or p_volunteer_hours <= 0
     or p_volunteer_hours > 504 then
    raise exception 'Enter sitting hours greater than 0 and no more than 504' using errcode = '22023';
  end if;

  if public.current_app_role() = 'master' then
    update public.sitter_feedback
    set sitting_date = p_sitting_date,
        volunteer_hours = p_volunteer_hours
    where id = p_feedback_id;
  else
    update public.sitter_feedback sf
    set sitting_date = p_sitting_date,
        volunteer_hours = p_volunteer_hours
    where sf.id = p_feedback_id
      and exists (
        select 1
        from public.dog_raisers dr
        where dr.dog_id = sf.dog_id
          and dr.user_id = (select auth.uid())
      );
  end if;

  if not found then
    raise exception 'Sitter feedback was not found or this Raiser is not assigned to its dog' using errcode = 'P0002';
  end if;
end;
$$;

revoke all on function public.update_sitter_feedback_sitting_details(uuid, date, numeric) from public;
grant execute on function public.update_sitter_feedback_sitting_details(uuid, date, numeric) to authenticated;
