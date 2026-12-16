create table public.raiser_card_raisers (
  card_id uuid not null references public.raiser_cards (id) on delete cascade,
  user_id uuid not null references public.profiles (user_id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (card_id, user_id)
);

insert into public.raiser_card_raisers (card_id, user_id)
select card.id, card.raiser_user_id
from public.raiser_cards card
join public.profiles profile
  on profile.user_id = card.raiser_user_id
 and profile.role = 'raiser'
where card.category = 'alumni'
on conflict do nothing;

alter table public.raiser_card_raisers enable row level security;

revoke all on public.raiser_card_raisers from public, anon, authenticated;
grant select on public.raiser_card_raisers to authenticated;

create policy "Masters read Alumni card Raiser assignments"
  on public.raiser_card_raisers for select to authenticated
  using (public.current_app_role() = 'master');

create or replace function public.replace_alumni_card_raisers(
  p_card_id uuid,
  p_raiser_user_ids uuid[]
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  if public.current_app_role() is distinct from 'master' then
    raise exception 'Only a Master can manage Alumni card assignments' using errcode = '42501';
  end if;

  if not exists (
    select 1
    from public.raiser_cards
    where id = p_card_id and category = 'alumni'
  ) then
    raise exception 'Alumni card was not found' using errcode = 'P0002';
  end if;

  if exists (
    select 1
    from unnest(coalesce(p_raiser_user_ids, '{}'::uuid[])) selected(user_id)
    left join public.profiles profile on profile.user_id = selected.user_id
    where profile.user_id is null or profile.role <> 'raiser'
  ) then
    raise exception 'Every linked account must have the Raiser role' using errcode = '22023';
  end if;

  delete from public.raiser_card_raisers
  where card_id = p_card_id;

  insert into public.raiser_card_raisers (card_id, user_id)
  select p_card_id, selected.user_id
  from (
    select distinct ids.user_id
    from unnest(coalesce(p_raiser_user_ids, '{}'::uuid[])) as ids(user_id)
  ) selected;
end;
$$;

revoke all on function public.replace_alumni_card_raisers(uuid, uuid[]) from public;
grant execute on function public.replace_alumni_card_raisers(uuid, uuid[]) to authenticated;
