alter table public.profiles
  add column phone text not null default '';

alter table public.profiles
  add constraint profiles_phone_format
  check (
    phone = ''
    or (
      phone = btrim(phone)
      and length(phone) <= 32
      and phone ~ '^[+]?[0-9(). -]+$'
      and length(regexp_replace(phone, '[^0-9]', '', 'g')) between 7 and 15
    )
  );

revoke select on public.profiles from authenticated;
grant select (user_id, email, display_name, role, created_at, updated_at)
  on public.profiles to authenticated;

create function public.get_my_profile_phone()
returns text
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select phone
  from public.profiles
  where user_id = (select auth.uid())
$$;

revoke all on function public.get_my_profile_phone() from public;
grant execute on function public.get_my_profile_phone() to authenticated;

create function public.set_my_profile_phone(p_phone text)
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
  if v_phone <> ''
     and (
       length(v_phone) > 32
       or v_phone !~ '^[+]?[0-9(). -]+$'
       or length(regexp_replace(v_phone, '[^0-9]', '', 'g')) not between 7 and 15
     ) then
    raise exception 'Enter a phone number containing 7 to 15 digits' using errcode = '22023';
  end if;

  update public.profiles
  set phone = v_phone, updated_at = now()
  where user_id = (select auth.uid());
  if not found then
    raise exception 'Account profile not found' using errcode = 'P0002';
  end if;
end;
$$;

revoke all on function public.set_my_profile_phone(text) from public;
grant execute on function public.set_my_profile_phone(text) to authenticated;

create function public.has_accepted_sitting_for_dog(p_dog_id text)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select coalesce(public.current_app_role()::text, '') = 'sitter'
    and exists (
      select 1
      from public.sitting_requests sr
      join public.availability_blocks b on b.id = sr.block_id
      where b.dog_id::text = p_dog_id
        and sr.sitter_user_id = (select auth.uid())
        and sr.status = 'accepted'
    )
$$;

revoke all on function public.has_accepted_sitting_for_dog(text) from public;
grant execute on function public.has_accepted_sitting_for_dog(text) to authenticated;

create policy "Accepted sitters can read sitter sheets"
  on storage.objects for select to authenticated
  using (
    bucket_id = 'sitter-sheets'
    and name ~ '^[0-9a-f-]{36}/sitter-sheet[.]pdf$'
    and public.has_accepted_sitting_for_dog((storage.foldername(name))[1])
  );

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
       and exists (
         select 1 from public.dog_raisers party
         where party.dog_id = b.dog_id and party.user_id = (select auth.uid())
       )
      then max(sitter.email)
      else null
    end,
    case
      when sr.status = 'accepted'
       and exists (
         select 1 from public.dog_raisers party
         where party.dog_id = b.dog_id and party.user_id = (select auth.uid())
       )
      then max(sitter.phone)
      else null
    end,
    case
      when sr.status = 'accepted'
       and sr.sitter_user_id = (select auth.uid())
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

revoke all on function public.get_sitting_requests() from public;
grant execute on function public.get_sitting_requests() to authenticated;
