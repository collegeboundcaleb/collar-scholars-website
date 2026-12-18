alter table public.sitting_requests
  add column if not exists cancellation_reason text;

alter table public.sitting_requests
  drop constraint if exists sitting_requests_cancellation_reason_check,
  add constraint sitting_requests_cancellation_reason_check
    check (
      cancellation_reason is null
      or (cancellation_reason = 'not_held' and status = 'canceled')
    );

create or replace function public.delete_sitter_feedback_draft(p_feedback_id uuid)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_feedback public.sitter_feedback%rowtype;
begin
  select * into v_feedback
  from public.sitter_feedback
  where id = p_feedback_id
  for update;

  if not found then
    raise exception 'Feedback draft was not found' using errcode = 'P0002';
  end if;
  if v_feedback.sitter_user_id is distinct from auth.uid() then
    raise exception 'Only the sitter who created this draft can discard it' using errcode = '42501';
  end if;
  if v_feedback.feedback_status <> 'draft' then
    raise exception 'Only an unsubmitted draft can be discarded' using errcode = '23514';
  end if;

  delete from public.sitter_feedback where id = p_feedback_id;
end;
$$;

create or replace function public.mark_sitting_request_not_held(p_request_id uuid)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_role text := public.current_app_role()::text;
  v_request public.sitting_requests%rowtype;
  v_dog_id uuid;
begin
  if coalesce(v_role, '') not in ('master', 'raiser') then
    raise exception 'Only an assigned Raiser or Master can close a sitting as not held'
      using errcode = '42501';
  end if;

  select * into v_request
  from public.sitting_requests
  where id = p_request_id
  for update;
  if not found then
    raise exception 'Sitting request was not found' using errcode = 'P0002';
  end if;

  select dog_id into v_dog_id
  from public.availability_blocks
  where id = v_request.block_id;

  if v_role = 'raiser' and not exists (
    select 1 from public.dog_raisers dr
    where dr.dog_id = v_dog_id and dr.user_id = auth.uid()
  ) then
    raise exception 'You are not assigned to this dog' using errcode = '42501';
  end if;
  if v_request.status <> 'accepted' or v_request.completed_at is not null then
    raise exception 'Only an uncompleted accepted sitting can be closed as not held'
      using errcode = '23514';
  end if;
  if v_request.request_end_at > now() then
    raise exception 'A sitting can only be closed as not held after its scheduled end'
      using errcode = '23514';
  end if;
  if exists (
    select 1 from public.sitter_feedback sf
    where sf.request_id = p_request_id
  ) then
    raise exception 'Discard the saved draft first, or resolve the submitted feedback'
      using errcode = '23514';
  end if;

  update public.sitting_requests
  set status = 'canceled',
      canceled_by = auth.uid(),
      canceled_at = now(),
      cancellation_reason = 'not_held'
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
  completed_at timestamptz,
  decided_by uuid,
  completed_by uuid,
  canceled_by uuid,
  cancellation_reason text,
  feedback_status text,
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
    sr.cancellation_reason,
    sf.feedback_status,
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
  left join public.sitter_feedback sf on sf.request_id = sr.id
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
    sr.decided_by, sr.completed_by, sr.canceled_by, sr.cancellation_reason,
    sf.feedback_status, decision_maker.display_name, completion_maker.display_name,
    cancellation_maker.display_name
  order by sr.request_start_at desc;
end;
$$;

revoke all on function public.delete_sitter_feedback_draft(uuid) from public, anon;
revoke all on function public.mark_sitting_request_not_held(uuid) from public, anon;
revoke all on function public.get_sitting_requests() from public, anon;
grant execute on function public.delete_sitter_feedback_draft(uuid) to authenticated;
grant execute on function public.mark_sitting_request_not_held(uuid) to authenticated;
grant execute on function public.get_sitting_requests() to authenticated;
