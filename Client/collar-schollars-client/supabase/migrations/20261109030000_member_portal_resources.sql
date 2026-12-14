create table public.portal_sections (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique check (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
  title text not null check (length(btrim(title)) between 1 and 120),
  summary text not null default '',
  body text not null default '',
  visibility_roles public.app_role[] not null default array['master', 'raiser', 'sitter', 'member']::public.app_role[],
  sort_order integer not null default 0,
  published boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint portal_sections_roles_not_empty check (cardinality(visibility_roles) > 0)
);

alter table public.portal_sections enable row level security;

create policy "Members can read portal sections for their role"
  on public.portal_sections for select to authenticated
  using (
    published
    and (select public.current_app_role()) = any (visibility_roles)
  );

create policy "Masters manage portal sections"
  on public.portal_sections for all to authenticated
  using ((select public.current_app_role()) = 'master')
  with check ((select public.current_app_role()) = 'master');

grant select, insert, update, delete on public.portal_sections to authenticated;

create table public.portal_links (
  id uuid primary key default gen_random_uuid(),
  section_id uuid not null references public.portal_sections (id) on delete cascade,
  title text not null check (length(btrim(title)) between 1 and 120),
  url text not null check (url ~ '^https?://'),
  description text not null default '',
  sort_order integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.portal_links enable row level security;

create policy "Members can read links in visible portal sections"
  on public.portal_links for select to authenticated
  using (
    (select public.current_app_role()) = 'master'
    or exists (
      select 1
      from public.portal_sections s
      where s.id = section_id
        and s.published
        and (select public.current_app_role()) = any (s.visibility_roles)
    )
  );

create policy "Masters manage portal links"
  on public.portal_links for all to authenticated
  using ((select public.current_app_role()) = 'master')
  with check (
    (select public.current_app_role()) = 'master'
    and exists (select 1 from public.portal_sections s where s.id = section_id)
  );

grant select, insert, update, delete on public.portal_links to authenticated;

insert into public.portal_sections
  (slug, title, summary, body, visibility_roles, sort_order)
values
  (
    'member-essentials',
    'Member essentials',
    'Club and Canine Companions links in one place.',
    'Start here for official club updates, Canine Companions information, and shared member files.',
    array['master', 'raiser', 'sitter', 'member']::public.app_role[],
    10
  ),
  (
    'official-volunteer',
    'Become an official Canine Companions volunteer',
    'All Collar Scholars members should complete the volunteer application and orientation.',
    'The application takes about five minutes. If you are interested in puppy raising, do not request or complete a Puppy Raiser Application from Canine Companions until you have spoken with a club officer and completed the club''s steps first.

After applying, watch for an email with the volunteer orientation video. Watch the video and reply to that email with its secret code. The orientation link is included below if you would rather watch before the email arrives; still reply with the code when Canine Companions contacts you.

The volunteer handbook is optional but recommended. Contact a club officer if you need help.',
    array['master', 'raiser', 'sitter', 'member']::public.app_role[],
    20
  ),
  (
    'service-dog-basics',
    'Service dogs and assistance animals',
    'A practical introduction to service dogs, therapy animals, and emotional support animals.',
    'Under the ADA, a service animal is generally a dog individually trained to do work or perform tasks for a person with a disability. A trained miniature horse may also qualify in some circumstances. Examples of tasks include guiding a person who is blind, alerting to a medical episode, interrupting a PTSD nightmare, or providing trained pressure therapy. Comfort from an animal''s presence alone is not a trained task.

Service dogs must be housebroken and under their handler''s control in public. Federal law does not require a service dog to be registered or certified, come from a professional organization, wear a vest, or be a particular breed.

Therapy animals visit places such as hospitals, schools, or nursing homes by invitation; they do not have the same general public-access rights as service animals. Emotional support animals provide disability-related support, usually without task training. Their housing rules differ from service-dog public-access rules. For current legal guidance, consult the official ADA and HUD resources linked here.',
    array['master', 'raiser', 'sitter', 'member']::public.app_role[],
    30
  ),
  (
    'disability-and-dog-etiquette',
    'Disability and service-dog etiquette',
    'Respect the person, their choices, and the dog’s working focus.',
    'Speak directly to the person, not to an attendant or their service dog. Ask before offering help or touching mobility equipment, and do not ask about someone''s disability. Avoid assumptions about what a person can do, and use respectful, current language.

Do not pet, feed, call to, whistle at, or distract a working dog. Ask the handler before interacting; the dog may be working on a task. Speak to the person rather than the dog, approach calmly, and let the handler decide whether an interaction is appropriate.

These are introductory reminders, not a substitute for the original Canine Companions guidance linked below.',
    array['master', 'raiser', 'sitter', 'member']::public.app_role[],
    40
  ),
  (
    'canine-companions-program',
    'Canine Companions dogs and programs',
    'Learn how dogs progress through the program and the types of teams Canine Companions serves.',
    'A Future Service Dog is a Canine Companions puppy being raised by a volunteer, generally from about 3–18 months of age, before entering professional training. Puppies may arrive at about three months old or as a prison puppy at approximately ten months. A Service Dog in Training has entered professional training but has not yet been placed.

Canine Companions also partners dogs with adults and children with disabilities, veterans, and people with facility-dog programs. A facility dog works with a professional facilitator in a setting such as healthcare, education, or visitation; it is not the same role as a service dog partnered with an individual.

Program stages and eligibility can change. Visit Canine Companions’ official pages for current details.',
    array['master', 'raiser', 'sitter', 'member']::public.app_role[],
    50
  ),
  (
    'puppy-sitter-guide',
    'Puppy sitter guide',
    'Sitting supports raisers and gives puppies practice working with new handlers.',
    'Puppy sitters provide safe, loving care when a puppy cannot accompany its raiser. Sitting shifts are usually short, and sitters may be eligible to report community service hours.

Our club uses different sitter permissions. Basic sitters may care for puppies on campus but may not take them to class, on campus buses, into dorms, or into off-campus public buildings. Overnight sitters and raiser-prospect sitters may have additional permissions after completing the applicable house check and outing requirements. Ask an officer before taking a puppy somewhere you are unsure about.

To qualify, attend a general meeting and two training circles, pass the written sitter certification, and pass a handling assessment. Sitters are expected to attend at least one meeting each month. Requirements may be updated by officers, so confirm current steps with the club.',
    array['master', 'raiser', 'sitter']::public.app_role[],
    60
  ),
  (
    'puppy-sitter-resources',
    'Puppy sitter resources',
    'Useful manuals, forms, communication groups, and service-hour guidance.',
    'Use the in-app Sitter Sheet from the portal navigation to view availability and request sitting shifts; the old shared calendar is no longer used.

After a shift, submit the sitter feedback form. For service hours, submit an impact in GivePulse and contact an officer to approve it. The backpack document is a helpful reference for what to bring.

Join the volunteer or raiser/sitter group chats when appropriate. Ask a UARK officer or raiser before relying on broad regional or national groups, since practices can differ. Keep puppy, client, and medical information private; do not post restricted training or health details on social media.',
    array['master', 'raiser', 'sitter']::public.app_role[],
    70
  ),
  (
    'puppy-raiser-pathway',
    'Puppy raiser pathway',
    'Raiser prospects begin as sitters and work with officers through the club’s preparation steps.',
    'Puppy raisers provide a safe home, attend two Canine Companions-approved training classes each month, teach foundational skills and 32 basic commands, socialize the puppy appropriately, and work with Canine Companions through the puppy’s development. Raisers generally care for a puppy for about 11–18 months before the dog moves to professional training.

Before applying to Canine Companions, complete the club’s raiser process and speak with an officer. The process includes meeting club and sitter requirements, puppy sitting at least twice, submitting the club raising form before the Canine Companions form, an interview, and a residential check.

Raising requires time and planning for classes, socialization, supervision, transport, and puppy expenses. Officers can explain current class options and available financial assistance; do not assume club funds will cover costs. Puppies are generally Labrador Retrievers, Golden Retrievers, or crosses, but sex, breed mix, and color are not guaranteed.

Raiser prospects are sitters, so sitter resources remain relevant while you explore the pathway.',
    array['master', 'raiser', 'sitter']::public.app_role[],
    80
  ),
  (
    'raiser-resources',
    'Raiser resources',
    'Quick access to raiser manuals, forms, supply information, and training references.',
    'The main raiser folder contains the puppy manual, training materials, pantry sign-out information, and club documents. Some forms are sensitive or require officer approval—read the instructions and contact the listed officer before submitting financial, liability, or payment documents.

Use the pantry request form for additions and checkouts, and sign the pantry agreement before requesting pantry access. Ask an officer before using regional or national raiser group chats because local expectations can differ.

Keep puppy health details, professional training reports, and other restricted information private.',
    array['master', 'raiser']::public.app_role[],
    90
  ),
  (
    'social-media-guidelines',
    'Social media guidelines',
    'Share the mission respectfully and protect the dogs, clients, and people in our community.',
    'Tag Canine Companions appropriately: @CanineCompanions on Facebook, YouTube, and LinkedIn; @CanineOrg on Instagram, TikTok, and X/Twitter. Common hashtags include #leadwithindependence, #weareindependence, #caninecompanions, #caninevolunteer, and #caninepuppyraiser.

Choose clear, natural photos and follow current Canine Companions rules for gear and public outings. Keep the dog leashed and under control. Avoid using flash when natural light is sufficient, and do not post unsafe puppy behavior, private client information, medical details, or professional training reports.

Be respectful, accurate, and mindful that public posts reflect on both the club and Canine Companions. When in doubt, ask an officer before posting.',
    array['master', 'raiser', 'sitter', 'member']::public.app_role[],
    100
  );

insert into public.portal_links (section_id, title, url, description, sort_order)
select s.id, l.title, l.url, l.description, l.sort_order
from (
  values
    ('member-essentials', 'Collar Scholars on HogSync', 'https://hogsync.uark.edu/csua/home/', 'Official club page and announcements.', 10),
    ('member-essentials', 'Canine Companions', 'https://canine.org/', 'The national service-dog organization we partner with.', 20),
    ('member-essentials', 'Collar Scholars Instagram', 'https://www.instagram.com/collarscholars_uark/', 'Club news and photos.', 30),
    ('member-essentials', 'Collar Scholars Facebook', 'https://www.facebook.com/collar.scholars.uark', 'Club updates and community posts.', 40),
    ('member-essentials', 'Collar Scholars Google Drive', 'https://example.invalid/private-resource', 'Shared club documents.', 50),

    ('official-volunteer', 'Canine Companions Volunteer Application', 'https://canine.tfaforms.net/f/BVII', 'Complete the official volunteer application.', 10),
    ('official-volunteer', 'Volunteer Orientation Video', 'https://vimeo.com/1002145365/90ee5095f4?share=copy', 'Watch the video and reply to the orientation email with its secret code.', 20),
    ('official-volunteer', 'Volunteer Handbook', 'https://example.invalid/private-resource', 'Optional reference handbook for volunteers.', 30),

    ('service-dog-basics', 'ADA: Service Animals', 'https://www.ada.gov/topics/service-animals/', 'Official overview of ADA service-animal guidance.', 10),
    ('service-dog-basics', 'ADA: Service Animal FAQs', 'https://www.ada.gov/resources/service-animals-faqs/', 'Answers to common service-animal questions.', 20),
    ('service-dog-basics', 'ADA: Service Animal Requirements', 'https://www.ada.gov/resources/service-animals-2010-requirements/', 'ADA requirements, including miniature horses.', 30),
    ('service-dog-basics', 'HUD: Assistance Animals and Fair Housing', 'https://www.hud.gov/helping-americans/assistance-animals', 'Housing guidance for assistance animals.', 40),

    ('disability-and-dog-etiquette', 'Canine Companions: For the Community', 'https://canine.org/about/resources/for-the-community/', 'Original community and disability etiquette resource.', 10),

    ('canine-companions-program', 'Who We Serve', 'https://canine.org/service-dogs/our-dogs/who-we-serve/', 'People and communities served by Canine Companions dogs.', 10),
    ('canine-companions-program', 'Service Dogs for Veterans', 'https://canine.org/service-dogs/our-dogs/service-dogs-for-veterans/', 'Program information for veterans.', 20),
    ('canine-companions-program', 'Medical Alert Dogs', 'https://canine.org/service-dogs/our-dogs/medical-alert-dogs/', 'Medical alert dog program.', 30),
    ('canine-companions-program', 'Facility Dogs', 'https://canine.org/service-dogs/our-dogs/facility-dogs/', 'Facility-dog program information.', 40),

    ('puppy-sitter-guide', 'HogSync Sitter Interest Form', 'https://cglink.me/2uB/s296', 'Tell the club you are interested in puppy sitting.', 10),
    ('puppy-sitter-resources', 'Sitter Feedback Form', 'https://cglink.me/2uB/s1508', 'Complete after each sitting shift.', 10),
    ('puppy-sitter-resources', 'Puppy Sitter Backpack Guide', 'https://example.invalid/private-resource', 'Reference for what to bring on a shift.', 20),
    ('puppy-sitter-resources', 'Collar Scholars GivePulse', 'https://www.givepulse.com/group/1215662-canine-companions-collar-scholars', 'Submit impacts for service hours, then ask an officer to approve them.', 30),
    ('puppy-sitter-resources', 'Arkansas Diamond Chapter GroupMe', 'https://example.invalid/private-resource', 'Arkansas volunteer group; follow officer guidance before joining.', 40),
    ('puppy-sitter-resources', 'UARK Raisers and Sitters GroupMe', 'https://example.invalid/private-resource', 'UARK raiser and sitter communication group.', 50),
    ('puppy-sitter-resources', 'College Puppy Sitter Manual', 'https://example.invalid/private-resource', 'Official college puppy sitter reference.', 60),
    ('puppy-sitter-resources', 'UARK Sitter Manual', 'https://example.invalid/private-resource', 'Local sitter reference and expectations.', 70),
    ('puppy-sitter-resources', 'Collar Scholars Shared Drive', 'https://example.invalid/private-resource', 'Additional club documents and forms.', 80),

    ('puppy-raiser-pathway', 'Raiser Interest Form', 'https://cglink.me/2uB/s1625', 'Share your interest so officers can guide you through next steps.', 10),
    ('raiser-resources', 'Puppy Raiser Main Folder', 'https://example.invalid/private-resource', 'Main folder for manuals, forms, and training resources.', 10),
    ('raiser-resources', 'SCR College Puppy Raisers GroupMe', 'https://example.invalid/private-resource', 'Regional college raiser community; ask an officer before joining.', 20),
    ('raiser-resources', 'Arkansas Diamond Chapter GroupMe', 'https://example.invalid/private-resource', 'Arkansas volunteer community.', 30),
    ('raiser-resources', 'College Puppy Raisers GroupMe', 'https://example.invalid/private-resource', 'National college raiser community; ask an officer before joining.', 40),
    ('raiser-resources', 'Puppy Manual', 'https://example.invalid/private-resource', 'Puppy care and training reference.', 50),
    ('raiser-resources', 'Club Information Folder', 'https://example.invalid/private-resource', 'Club information, sitter information, and related documents.', 55),
    ('raiser-resources', 'Raiser Manuals Folder', 'https://example.invalid/private-resource', 'College raiser handbook, puppy manuals, timelines, and related references.', 56),
    ('raiser-resources', 'Raiser Forms Folder', 'https://example.invalid/private-resource', 'Raiser forms and email templates. Some forms require officer guidance.', 57),
    ('raiser-resources', 'Training Guides Folder', 'https://example.invalid/private-resource', 'Canine Companions training guides and reference PDFs.', 58),
    ('raiser-resources', 'Puppy Pantry Sign-out Sheet', 'https://example.invalid/private-resource', 'Browse pantry inventory.', 60),
    ('raiser-resources', 'Pantry Check-out and Request Form', 'https://example.invalid/private-resource', 'Request items or submit a pantry checkout.', 70),
    ('raiser-resources', 'Pantry Agreement', 'https://example.invalid/private-resource', 'Sign and email to collars@uark.edu to request pantry access.', 80),
    ('raiser-resources', 'Grooming Training Video', 'https://vimeo.com/951281876?share=copy', 'Canine Companions grooming video.', 90),
    ('raiser-resources', 'What is LIMA?', 'https://jimandhisdog.com/2025/11/08/what-is-lima-and-why-is-it-used-in-service-dog-training/', 'Introduction to least-intrusive, minimally aversive training.', 100)
) as l(section_slug, title, url, description, sort_order)
join public.portal_sections s on s.slug = l.section_slug;
