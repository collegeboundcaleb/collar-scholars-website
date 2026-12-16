create or replace function public.create_recurring_availability_blocks(
  p_dog_id uuid,
  p_occurrences jsonb,
  p_high_priority boolean default false
)
returns integer
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_occurrence jsonb;
  v_starts_at timestamptz;
  v_ends_at timestamptz;
  v_local_start timestamp without time zone;
  v_local_end timestamp without time zone;
  v_previous_local_start timestamp without time zone;
  v_first_start_time time;
  v_first_end_time time;
  v_first_day_offset integer;
  v_created integer := 0;
begin
  if coalesce(public.current_app_role()::text, '') not in ('master', 'raiser') then
    raise exception 'Only assigned Raisers and Masters can post availability' using errcode = '42501';
  end if;

  if jsonb_typeof(p_occurrences) is distinct from 'array' then
    raise exception 'A weekly schedule must contain between 1 and 104 dates' using errcode = '22023';
  end if;

  if jsonb_array_length(p_occurrences) < 1
     or jsonb_array_length(p_occurrences) > 104 then
    raise exception 'A weekly schedule must contain between 1 and 104 dates' using errcode = '22023';
  end if;

  for v_occurrence in select value from jsonb_array_elements(p_occurrences)
  loop
    if jsonb_typeof(v_occurrence) is distinct from 'object'
       or jsonb_typeof(v_occurrence -> 'starts_at') is distinct from 'string'
       or jsonb_typeof(v_occurrence -> 'ends_at') is distinct from 'string' then
      raise exception 'Each schedule occurrence must include a start and end time' using errcode = '22023';
    end if;

    v_starts_at := (v_occurrence ->> 'starts_at')::timestamptz;
    v_ends_at := (v_occurrence ->> 'ends_at')::timestamptz;
    v_local_start := v_starts_at at time zone 'America/Chicago';
    v_local_end := v_ends_at at time zone 'America/Chicago';

    if v_created = 0 then
      v_first_start_time := v_local_start::time;
      v_first_end_time := v_local_end::time;
      v_first_day_offset := v_local_end::date - v_local_start::date;
    elsif v_local_start::date <> v_previous_local_start::date + 7
       or v_local_start::time <> v_first_start_time
       or v_local_end::time <> v_first_end_time
       or v_local_end::date - v_local_start::date <> v_first_day_offset then
      raise exception 'Schedule occurrences must repeat weekly at the same local times' using errcode = '22023';
    end if;

    perform public.create_availability_block(
      p_dog_id,
      v_starts_at,
      v_ends_at,
      p_high_priority
    );

    v_previous_local_start := v_local_start;
    v_created := v_created + 1;
  end loop;

  return v_created;
end;
$$;

revoke all on function public.create_recurring_availability_blocks(uuid, jsonb, boolean) from public;
grant execute on function public.create_recurring_availability_blocks(uuid, jsonb, boolean) to authenticated;
