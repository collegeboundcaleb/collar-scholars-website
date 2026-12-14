create function public.remove_accepted_sitting(p_request_id uuid)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_request public.sitting_requests%rowtype;
  v_block public.availability_blocks%rowtype;
begin
  if coalesce(public.current_app_role()::text, '') not in ('master', 'raiser') then
    raise exception 'Only a Raiser or Master can remove an accepted sitting' using errcode = '42501';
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
       select 1
       from public.dog_raisers
       where dog_id = v_block.dog_id
         and user_id = (select auth.uid())
     ) then
    raise exception 'Only a Raiser assigned to this dog or a Master can remove this sitting' using errcode = '42501';
  end if;
  if v_request.status <> 'accepted' then
    raise exception 'Only an accepted sitting can be removed' using errcode = '23514';
  end if;

  update public.sitting_requests
  set status = 'canceled',
      canceled_by = (select auth.uid()),
      canceled_at = now()
  where id = p_request_id;
end;
$$;

revoke all on function public.remove_accepted_sitting(uuid) from public;
grant execute on function public.remove_accepted_sitting(uuid) to authenticated;
