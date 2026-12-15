create table public.public_page_content (
  slug text primary key check (slug in ('involved', 'events', 'raisers', 'support')),
  content jsonb not null default '{}'::jsonb check (jsonb_typeof(content) = 'object'),
  published boolean not null default true,
  updated_at timestamptz not null default now()
);

alter table public.public_page_content enable row level security;

create policy "Anonymous visitors can read published public pages"
  on public.public_page_content for select to anon
  using (published);

create policy "Signed-in visitors can read published public pages"
  on public.public_page_content for select to authenticated
  using (published or public.current_app_role() = 'master');

create policy "Masters manage public pages"
  on public.public_page_content for all to authenticated
  using (public.current_app_role() = 'master')
  with check (public.current_app_role() = 'master');

grant select on public.public_page_content to anon, authenticated;
grant insert, update, delete on public.public_page_content to authenticated;

insert into public.public_page_content (slug, content)
values
  (
    'involved',
    $json$
    {
      "eyebrow": "Ways to get involved",
      "title": "Get involved with Collar Scholars",
      "description": "Whether you have a little time or a lot to give, there’s a meaningful way to help future service dogs and the people they’ll serve.",
      "calendarUrl": "",
      "mainImageUrl": "",
      "mainButtons": [],
      "sections": [
        {"id":"join-club","title":"Join the Club","body":"Become a member and get hands-on with our raising program.","imageUrl":"","buttons":[{"id":"hogsync","label":"View Hogsync","url":"https://hogsync.uark.edu/csua/home/"}]},
        {"id":"attend-event","title":"Attend an Event","body":"See when our next event is and how you can attend!","imageUrl":"","buttons":[{"id":"events","label":"Learn More","url":"/events"}]},
        {"id":"puppy-sit","title":"Puppy Sit","body":"Puppy sitting is a crucial part of our mission. Learn how to become one today!","imageUrl":"","buttons":[{"id":"sitting-guide","label":"Learn More","url":"https://docs.google.com/document/d/e/2PACX-1vTWU4g14gqqQQwBDOa5q3T2_B9u77ZFJoaaiFVtjbPbuaBwmnY7kp8vGdfR3pUuR9pKXVWp9zw97CXy/pub"}]},
        {"id":"raise-puppy","title":"Become a Puppy Raiser","body":"Join the core of our mission by becoming a puppy raiser.","imageUrl":"","buttons":[{"id":"raiser-guide","label":"Learn More","url":"https://docs.google.com/document/d/e/2PACX-1vTIiqVCmZ7e9D9r7-KlI8I1TuUf_AbeOPQnsMxrBPCDt8ZOI84R887PofgisEgeC4I4CDIqrOR1dYQn/pub"}]},
        {"id":"canine-companions","title":"Canine Companions","body":"Learn more about Canine Companions and their mission!","imageUrl":"","buttons":[{"id":"canine-home","label":"Learn More","url":"https://canine.org/"}]},
        {"id":"diamond-chapter","title":"Join our Chapter","body":"Get involved locally by joining the Diamond Chapter of Canine Companions!","imageUrl":"","buttons":[{"id":"diamond-link","label":"Join","url":"https://canine.org/location/south-central/chapter/diamond-volunteer-chapter/"}]},
        {"id":"south-central","title":"Join our Region","body":"Learn more about the South Central Region of Canine Companions!","imageUrl":"","buttons":[{"id":"region-link","label":"Join","url":"https://canine.org/location/south-central/"}]},
        {"id":"donate","title":"Donate","body":"Support our mission directly through donations to the club!","imageUrl":"","buttons":[{"id":"donate-link","label":"Donate","url":"/support"}]}
      ]
    }
    $json$::jsonb
  ),
  (
    'events',
    $json$
    {
      "eyebrow": "Come learn, connect, and pitch in",
      "title": "Upcoming Events",
      "description": "Stay in the loop with everything Collar Scholars — from meetings to puppy socials to volunteer opportunities. Our live calendar has all the good stuff.",
      "calendarUrl": "https://calendar.google.com/calendar/embed?src=sponsor.collarscholarsuark%40gmail.com&ctz=America%2FChicago",
      "mainImageUrl": "",
      "mainButtons": [],
      "sections": []
    }
    $json$::jsonb
  ),
  (
    'raisers',
    $json$
    {
      "eyebrow": "Good dogs, great people",
      "title": "Our Raisers",
      "description": "Puppy Raisers are the heart of Collar Scholars, playing a pivotal role in shaping future service dogs in partnership with Canine Companions. They welcome a puppy into their lives, build foundational skills, and help each dog grow into a confident companion ready for professional training.",
      "calendarUrl": "",
      "mainImageUrl": "",
      "mainButtons": [
        {"id":"become-raiser","label":"Become a raiser","url":"https://docs.google.com/document/d/e/2PACX-1vTIiqVCmZ7e9D9r7-KlI8I1TuUf_AbeOPQnsMxrBPCDt8ZOI84R887PofgisEgeC4I4CDIqrOR1dYQn/pub"},
        {"id":"support-raisers","label":"Support our raisers","url":"/support"}
      ],
      "sections": []
    }
    $json$::jsonb
  ),
  (
    'support',
    $json$
    {
      "eyebrow": "Help make more good days possible",
      "title": "Support Collar Scholars Canine Companions",
      "description": "Your donation helps us raise and train service dogs that transform lives. Every contribution ensures proper care, training, and support for these incredible animals.",
      "calendarUrl": "",
      "mainImageUrl": "",
      "mainButtons": [
        {"id":"amazon","label":"Amazon","url":"https://www.amazon.com/hz/wishlist/ls/1J00TEEIHV1PI?ref_=wl_share"},
        {"id":"bonfire","label":"Bonfire","url":"https://www.bonfire.com/store/collarscholarsuark/"}
      ],
      "sections": []
    }
    $json$::jsonb
  )
on conflict (slug) do nothing;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'public-page-media',
  'public-page-media',
  true,
  8388608,
  array['image/jpeg', 'image/png', 'image/webp', 'application/pdf']
)
on conflict (id) do update
set public = excluded.public,
    file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

create policy "Public can read public page media"
  on storage.objects for select to public
  using (bucket_id = 'public-page-media');

create policy "Masters manage public page media"
  on storage.objects for all to authenticated
  using (
    bucket_id = 'public-page-media'
    and public.current_app_role() = 'master'
  )
  with check (
    bucket_id = 'public-page-media'
    and public.current_app_role() = 'master'
  );
