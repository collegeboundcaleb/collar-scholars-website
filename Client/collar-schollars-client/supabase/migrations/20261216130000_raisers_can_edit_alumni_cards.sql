insert into public.raiser_card_raisers (card_id, user_id)
select card.id, dog_raiser.user_id
from public.raiser_cards card
join public.dogs dog
  on lower(btrim(dog.name)) = lower(btrim(card.dog_name))
join public.dog_raisers dog_raiser on dog_raiser.dog_id = dog.id
where card.category = 'alumni'
on conflict do nothing;

drop policy "Assigned Raisers can read their dog cards" on public.raiser_cards;
create policy "Assigned Raisers can read their dog cards"
  on public.raiser_cards for select to authenticated
  using (
    public.current_app_role() = 'raiser'
    and category in ('current', 'alumni')
    and exists (
      select 1
      from public.dogs dog
      join public.dog_raisers dog_raiser on dog_raiser.dog_id = dog.id
      where lower(btrim(dog.name)) = lower(btrim(raiser_cards.dog_name))
        and dog_raiser.user_id = (select auth.uid())
    )
  );

drop policy "Assigned Raisers can update their dog cards" on public.raiser_cards;
create policy "Assigned Raisers can update their dog cards"
  on public.raiser_cards for update to authenticated
  using (
    public.current_app_role() = 'raiser'
    and category in ('current', 'alumni')
    and exists (
      select 1
      from public.dogs dog
      join public.dog_raisers dog_raiser on dog_raiser.dog_id = dog.id
      where lower(btrim(dog.name)) = lower(btrim(raiser_cards.dog_name))
        and dog_raiser.user_id = (select auth.uid())
    )
  )
  with check (
    public.current_app_role() = 'raiser'
    and category in ('current', 'alumni')
    and exists (
      select 1
      from public.dogs dog
      join public.dog_raisers dog_raiser on dog_raiser.dog_id = dog.id
      where lower(btrim(dog.name)) = lower(btrim(raiser_cards.dog_name))
        and dog_raiser.user_id = (select auth.uid())
    )
  );
