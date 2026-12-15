alter table public.public_page_content
  drop constraint if exists public_page_content_slug_check;

alter table public.public_page_content
  add constraint public_page_content_slug_check
  check (slug in ('home', 'involved', 'events', 'raisers', 'support'));

insert into public.public_page_content (slug, content)
values (
  'home',
  $json$
  {
    "home": {
      "heroTitle": "Collar Scholars at the University of Arkansas",
      "heroSubtitle": "Join us in raising service dogs and changing lives—one paw at a time!",
      "heroImageUrl": "",
      "heroButtons": [
        {"id":"get-involved","label":"Get Involved","url":"/involved"},
        {"id":"support","label":"Support","url":"/support"}
      ],
      "aboutTitle": "About Us",
      "aboutIntro": "Collar Scholars is a registered University of Arkansas student organization. In partnership with Canine Companions, we help prepare future service dogs for professional training.",
      "aboutImageUrl": "",
      "aboutPhotoCaption": "Students, volunteers, and a future service dog",
      "aboutSubheading": "Ways to take part",
      "aboutRoles": [
        {"id":"puppy-raisers","title":"Puppy Raisers","description":"Build foundational skills and help puppies grow with confidence."},
        {"id":"puppy-sitters","title":"Puppy Sitters","description":"Give Raisers support by caring for the dogs when needed."},
        {"id":"general-members","title":"General Members","description":"Join events and help the campus community learn about service dogs."}
      ],
      "aboutClosing": "Every role helps these dogs prepare for a future of greater independence and companionship."
    }
  }
  $json$::jsonb
)
on conflict (slug) do nothing;
