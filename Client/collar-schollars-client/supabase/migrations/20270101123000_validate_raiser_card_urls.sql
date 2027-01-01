update public.raiser_cards
set instagram_url = null,
    updated_at = now()
where instagram_url is not null
  and (
    btrim(instagram_url) = ''
    or btrim(instagram_url) !~* '^https?://[^/@[:space:]]+([/?#][^[:space:]]*)?$'
  );

update public.raiser_cards
set facebook_url = null,
    updated_at = now()
where facebook_url is not null
  and (
    btrim(facebook_url) = ''
    or btrim(facebook_url) !~* '^https?://[^/@[:space:]]+([/?#][^[:space:]]*)?$'
  );

alter table public.raiser_cards
  drop constraint if exists raiser_cards_instagram_url_http,
  drop constraint if exists raiser_cards_facebook_url_http,
  add constraint raiser_cards_instagram_url_http
    check (
      instagram_url is null
      or (
        instagram_url = btrim(instagram_url)
        and instagram_url ~* '^https?://[^/@[:space:]]+([/?#][^[:space:]]*)?$'
      )
    ),
  add constraint raiser_cards_facebook_url_http
    check (
      facebook_url is null
      or (
        facebook_url = btrim(facebook_url)
        and facebook_url ~* '^https?://[^/@[:space:]]+([/?#][^[:space:]]*)?$'
      )
    );
