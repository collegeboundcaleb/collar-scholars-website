alter table public.raiser_cards
  drop constraint if exists raiser_cards_bio_max_length;

alter table public.raiser_cards
  add constraint raiser_cards_bio_max_length
  check (char_length(bio) <= 1000);
