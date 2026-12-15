create function public.validate_sitter_feedback_doorway_behavior()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  if array_ndims(new.doorway_behavior) is distinct from 1
     or array_lower(new.doorway_behavior, 1) is distinct from 1
     or cardinality(new.doorway_behavior) <> 2
     or not coalesce(
       new.doorway_behavior[1] = any(array['Yes', 'No']::text[]),
       false
     )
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

revoke all on function public.validate_sitter_feedback_doorway_behavior() from public;
grant execute on function public.validate_sitter_feedback_doorway_behavior() to authenticated;

create trigger validate_sitter_feedback_doorway_behavior
  before insert or update of doorway_behavior
  on public.sitter_feedback
  for each row
  execute function public.validate_sitter_feedback_doorway_behavior();
