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

  if v_request.status <> 'accepted' then
    raise exception 'Feedback can be submitted only for an accepted sitting' using errcode = '23514';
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

revoke all on function public.submit_sitter_feedback(
  uuid, text, numeric, text, text, text, text, text, text[], text, text, text, text, text
) from public;
grant execute on function public.submit_sitter_feedback(
  uuid, text, numeric, text, text, text, text, text, text[], text, text, text, text, text
) to authenticated;
