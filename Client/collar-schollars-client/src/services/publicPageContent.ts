import { isSupabaseConfigured, requireSupabase } from '@/lib/supabase'
import type {
  HomePageContent,
  HomePageRole,
  PublicPageButton,
  PublicPageContent,
  PublicPageSection,
  PublicPageSlug,
} from '@/types/publicPages'

export const defaultHomePageContent: HomePageContent = {
  heroTitle: 'Collar Scholars at the University of Arkansas',
  heroSubtitle: 'Join us in raising service dogs and changing lives—one paw at a time!',
  heroImageUrl: '',
  heroButtons: [
    { id: 'get-involved', label: 'Get Involved', url: '/involved' },
    { id: 'support', label: 'Support', url: '/support' },
  ],
  aboutTitle: 'About Us',
  aboutIntro:
    'Collar Scholars is a registered University of Arkansas student organization. In partnership with Canine Companions, we help prepare future service dogs for professional training.',
  aboutImageUrl: '',
  aboutPhotoCaption: 'Students, volunteers, and a future service dog',
  aboutSubheading: 'Ways to take part',
  aboutRoles: [
    {
      id: 'puppy-raisers',
      title: 'Puppy Raisers',
      description: 'Build foundational skills and help puppies grow with confidence.',
    },
    {
      id: 'puppy-sitters',
      title: 'Puppy Sitters',
      description: 'Give Raisers support by caring for the dogs when needed.',
    },
    {
      id: 'general-members',
      title: 'General Members',
      description: 'Join events and help the campus community learn about service dogs.',
    },
  ],
  aboutClosing:
    'Every role helps these dogs prepare for a future of greater independence and companionship.',
}

export const defaultPublicPages: Record<PublicPageSlug, PublicPageContent> = {
  home: {
    eyebrow: '',
    title: 'Home',
    description: '',
    calendarUrl: '',
    mainImageUrl: '',
    mainButtons: [],
    sections: [],
    home: defaultHomePageContent,
  },
  involved: {
    eyebrow: 'Ways to get involved',
    title: 'Get involved with Collar Scholars',
    description:
      'Whether you have a little time or a lot to give, there’s a meaningful way to help future service dogs and the people they’ll serve.',
    calendarUrl: '',
    mainImageUrl: '',
    mainButtons: [],
    sections: [
      {
        id: 'join-club',
        title: 'Join the Club',
        body: 'Become a member and get hands-on with our raising program.',
        imageUrl: '',
        buttons: [
          { id: 'hogsync', label: 'View Hogsync', url: 'https://hogsync.uark.edu/csua/home/' },
        ],
      },
      {
        id: 'attend-event',
        title: 'Attend an Event',
        body: 'See when our next event is and how you can attend!',
        imageUrl: '',
        buttons: [{ id: 'events', label: 'Learn More', url: '/events' }],
      },
      {
        id: 'puppy-sit',
        title: 'Puppy Sit',
        body: 'Puppy sitting is a crucial part of our mission. Learn how to become one today!',
        imageUrl: '',
        buttons: [
          {
            id: 'sitting-guide',
            label: 'Learn More',
            url: 'https://docs.google.com/document/d/e/2PACX-1vTWU4g14gqqQQwBDOa5q3T2_B9u77ZFJoaaiFVtjbPbuaBwmnY7kp8vGdfR3pUuR9pKXVWp9zw97CXy/pub',
          },
        ],
      },
      {
        id: 'raise-puppy',
        title: 'Become a Puppy Raiser',
        body: 'Join the core of our mission by becoming a puppy raiser.',
        imageUrl: '',
        buttons: [
          {
            id: 'raiser-guide',
            label: 'Learn More',
            url: 'https://docs.google.com/document/d/e/2PACX-1vTIiqVCmZ7e9D9r7-KlI8I1TuUf_AbeOPQnsMxrBPCDt8ZOI84R887PofgisEgeC4I4CDIqrOR1dYQn/pub',
          },
        ],
      },
      {
        id: 'canine-companions',
        title: 'Canine Companions',
        body: 'Learn more about Canine Companions and their mission!',
        imageUrl: '',
        buttons: [{ id: 'canine-home', label: 'Learn More', url: 'https://canine.org/' }],
      },
      {
        id: 'diamond-chapter',
        title: 'Join our Chapter',
        body: 'Get involved locally by joining the Diamond Chapter of Canine Companions!',
        imageUrl: '',
        buttons: [
          {
            id: 'diamond-link',
            label: 'Join',
            url: 'https://canine.org/location/south-central/chapter/diamond-volunteer-chapter/',
          },
        ],
      },
      {
        id: 'south-central',
        title: 'Join our Region',
        body: 'Learn more about the South Central Region of Canine Companions!',
        imageUrl: '',
        buttons: [
          {
            id: 'region-link',
            label: 'Join',
            url: 'https://canine.org/location/south-central/',
          },
        ],
      },
      {
        id: 'donate',
        title: 'Donate',
        body: 'Support our mission directly through donations to the club!',
        imageUrl: '',
        buttons: [{ id: 'donate-link', label: 'Donate', url: '/support' }],
      },
    ],
  },
  events: {
    eyebrow: 'Come learn, connect, and pitch in',
    title: 'Upcoming Events',
    description:
      'Stay in the loop with everything Collar Scholars — from meetings to puppy socials to volunteer opportunities. Our live calendar has all the good stuff.',
    calendarUrl:
      'https://calendar.google.com/calendar/embed?src=sponsor.collarscholarsuark%40gmail.com&ctz=America%2FChicago',
    mainImageUrl: '',
    mainButtons: [],
    sections: [],
  },
  raisers: {
    eyebrow: 'Good dogs, great people',
    title: 'Our Raisers',
    description:
      'Puppy Raisers are the heart of Collar Scholars, playing a pivotal role in shaping future service dogs in partnership with Canine Companions. They welcome a puppy into their lives, build foundational skills, and help each dog grow into a confident companion ready for professional training.',
    calendarUrl: '',
    mainImageUrl: '',
    mainButtons: [
      {
        id: 'become-raiser',
        label: 'Become a raiser',
        url: 'https://docs.google.com/document/d/e/2PACX-1vTIiqVCmZ7e9D9r7-KlI8I1TuUf_AbeOPQnsMxrBPCDt8ZOI84R887PofgisEgeC4I4CDIqrOR1dYQn/pub',
      },
      { id: 'support-raisers', label: 'Support our raisers', url: '/support' },
    ],
    sections: [],
  },
  support: {
    eyebrow: 'Help make more good days possible',
    title: 'Support Collar Scholars Canine Companions',
    description:
      'Your donation helps us raise and train service dogs that transform lives. Every contribution ensures proper care, training, and support for these incredible animals.',
    calendarUrl: '',
    mainImageUrl: '',
    mainButtons: [
      {
        id: 'amazon',
        label: 'Amazon',
        url: 'https://www.amazon.com/hz/wishlist/ls/1J00TEEIHV1PI?ref_=wl_share',
      },
      {
        id: 'bonfire',
        label: 'Bonfire',
        url: 'https://www.bonfire.com/store/collarscholarsuark/',
      },
    ],
    sections: [],
  },
}

function copyPage(content: PublicPageContent): PublicPageContent {
  return structuredClone(content)
}

function normalizeButton(button: Partial<PublicPageButton>, index: number): PublicPageButton {
  return {
    id: typeof button.id === 'string' ? button.id : `button-${index + 1}`,
    label: typeof button.label === 'string' ? button.label : '',
    url: typeof button.url === 'string' ? button.url : '',
  }
}

function normalizeSection(section: Partial<PublicPageSection>, index: number): PublicPageSection {
  return {
    id: typeof section.id === 'string' ? section.id : `section-${index + 1}`,
    title: typeof section.title === 'string' ? section.title : '',
    body: typeof section.body === 'string' ? section.body : '',
    imageUrl: typeof section.imageUrl === 'string' ? section.imageUrl : '',
    buttons: Array.isArray(section.buttons)
      ? section.buttons.map((button, buttonIndex) =>
          normalizeButton(button as Partial<PublicPageButton>, buttonIndex),
        )
      : [],
  }
}

function normalizeHomeRole(role: Partial<HomePageRole>, index: number): HomePageRole {
  return {
    id: typeof role.id === 'string' ? role.id : `role-${index + 1}`,
    title: typeof role.title === 'string' ? role.title : '',
    description: typeof role.description === 'string' ? role.description : '',
  }
}

function normalizeHome(
  home: Partial<HomePageContent> | undefined,
  defaults: HomePageContent,
): HomePageContent {
  return {
    ...defaults,
    ...home,
    heroTitle: typeof home?.heroTitle === 'string' ? home.heroTitle : defaults.heroTitle,
    heroSubtitle:
      typeof home?.heroSubtitle === 'string' ? home.heroSubtitle : defaults.heroSubtitle,
    heroImageUrl:
      typeof home?.heroImageUrl === 'string' ? home.heroImageUrl : defaults.heroImageUrl,
    heroButtons: Array.isArray(home?.heroButtons)
      ? home.heroButtons.map((button, index) =>
          normalizeButton(button as Partial<PublicPageButton>, index),
        )
      : defaults.heroButtons,
    aboutTitle: typeof home?.aboutTitle === 'string' ? home.aboutTitle : defaults.aboutTitle,
    aboutIntro: typeof home?.aboutIntro === 'string' ? home.aboutIntro : defaults.aboutIntro,
    aboutImageUrl:
      typeof home?.aboutImageUrl === 'string' ? home.aboutImageUrl : defaults.aboutImageUrl,
    aboutPhotoCaption:
      typeof home?.aboutPhotoCaption === 'string'
        ? home.aboutPhotoCaption
        : defaults.aboutPhotoCaption,
    aboutSubheading:
      typeof home?.aboutSubheading === 'string' ? home.aboutSubheading : defaults.aboutSubheading,
    aboutRoles: Array.isArray(home?.aboutRoles)
      ? home.aboutRoles.map((role, index) =>
          normalizeHomeRole(role as Partial<HomePageRole>, index),
        )
      : defaults.aboutRoles,
    aboutClosing:
      typeof home?.aboutClosing === 'string' ? home.aboutClosing : defaults.aboutClosing,
  }
}

function normalizePage(
  slug: PublicPageSlug,
  content: Partial<PublicPageContent> | null,
): PublicPageContent {
  const defaults = copyPage(defaultPublicPages[slug])
  return {
    ...defaults,
    ...content,
    eyebrow: typeof content?.eyebrow === 'string' ? content.eyebrow : defaults.eyebrow,
    title: typeof content?.title === 'string' ? content.title : defaults.title,
    description:
      typeof content?.description === 'string' ? content.description : defaults.description,
    calendarUrl:
      typeof content?.calendarUrl === 'string' ? content.calendarUrl : defaults.calendarUrl,
    mainImageUrl:
      typeof content?.mainImageUrl === 'string' ? content.mainImageUrl : defaults.mainImageUrl,
    mainButtons: Array.isArray(content?.mainButtons)
      ? content.mainButtons.map((button, index) =>
          normalizeButton(button as Partial<PublicPageButton>, index),
        )
      : defaults.mainButtons,
    sections: Array.isArray(content?.sections)
      ? content.sections.map((section, index) =>
          normalizeSection(section as Partial<PublicPageSection>, index),
        )
      : defaults.sections,
    ...(slug === 'home' && defaults.home
      ? {
          home: normalizeHome(content?.home as Partial<HomePageContent> | undefined, defaults.home),
        }
      : {}),
  }
}

export async function loadPublicPageContent(slug: PublicPageSlug): Promise<PublicPageContent> {
  if (!isSupabaseConfigured) return copyPage(defaultPublicPages[slug])

  const { data, error } = await requireSupabase()
    .from('public_page_content')
    .select('content')
    .eq('slug', slug)
    .maybeSingle()
  if (error) throw error

  return normalizePage(slug, (data?.content ?? null) as Partial<PublicPageContent> | null)
}

export async function listManagedPublicPages(): Promise<
  { slug: PublicPageSlug; content: PublicPageContent }[]
> {
  const { data, error } = await requireSupabase()
    .from('public_page_content')
    .select('slug,content')
    .order('slug')
  if (error) throw error

  return (data ?? []).map((row) => ({
    slug: row.slug as PublicPageSlug,
    content: normalizePage(row.slug as PublicPageSlug, row.content as Partial<PublicPageContent>),
  }))
}

export async function savePublicPageContent(
  slug: PublicPageSlug,
  content: PublicPageContent,
): Promise<void> {
  const { error } = await requireSupabase()
    .from('public_page_content')
    .upsert(
      {
        slug,
        content: {
          eyebrow: content.eyebrow,
          title: content.title,
          description: content.description,
          calendarUrl: content.calendarUrl,
          mainImageUrl: content.mainImageUrl,
          mainButtons: content.mainButtons,
          sections: content.sections,
          ...(content.home ? { home: content.home } : {}),
        },
        published: true,
        updated_at: new Date().toISOString(),
      },
      { onConflict: 'slug' },
    )
  if (error) throw error
}

export function getPublicPageMediaUrls(content: Partial<PublicPageContent> | null): string[] {
  const urls = [
    content?.mainImageUrl,
    content?.home?.heroImageUrl,
    content?.home?.aboutImageUrl,
  ].filter((url): url is string => typeof url === 'string' && url.length > 0)

  if (Array.isArray(content?.sections)) {
    for (const section of content.sections) {
      if (typeof section?.imageUrl === 'string' && section.imageUrl) {
        urls.push(section.imageUrl)
      }
    }
  }

  return urls
}

function getPublicPageMediaPath(mediaUrl: string): string | null {
  try {
    const url = new URL(mediaUrl)
    const supabaseUrl = import.meta.env.VITE_SUPABASE_URL
    const supabaseOrigin = supabaseUrl ? new URL(supabaseUrl).origin : ''
    const publicBucketPrefix = '/storage/v1/object/public/public-page-media/'
    if (url.origin !== supabaseOrigin || !url.pathname.startsWith(publicBucketPrefix)) return null

    return url.pathname
      .slice(publicBucketPrefix.length)
      .split('/')
      .map((segment) => decodeURIComponent(segment))
      .join('/')
  } catch {
    return null
  }
}

export async function deletePublicPageMedia(mediaUrls: string[]): Promise<void> {
  const client = requireSupabase()
  const { data, error } = await client.from('public_page_content').select('content')
  if (error) throw error

  const referencedUrls = new Set(
    (data ?? []).flatMap((row) =>
      getPublicPageMediaUrls(row.content as Partial<PublicPageContent> | null),
    ),
  )
  const objectPaths = [
    ...new Set(
      mediaUrls
        .filter((url) => !referencedUrls.has(url))
        .map(getPublicPageMediaPath)
        .filter((path): path is string => path !== null && path.length > 0),
    ),
  ]
  if (!objectPaths.length) return

  const { error: deleteError } = await client.storage.from('public-page-media').remove(objectPaths)
  if (deleteError) throw deleteError
}

export async function uploadPublicPageMedia(file: File, allowPdf = true): Promise<string> {
  const allowedTypes = allowPdf
    ? ['image/jpeg', 'image/png', 'image/webp', 'application/pdf']
    : ['image/jpeg', 'image/png', 'image/webp']
  if (!allowedTypes.includes(file.type)) {
    throw new Error(
      allowPdf ? 'Choose a JPG, PNG, WebP, or PDF file.' : 'Choose a JPG, PNG, or WebP image file.',
    )
  }
  if (!file.size || file.size > 8 * 1024 * 1024) {
    throw new Error('Files must be larger than 0 bytes and no more than 8 MB.')
  }

  const extension = file.name.split('.').pop()?.toLowerCase() || 'bin'
  const path = `${crypto.randomUUID()}.${extension}`
  const bucket = requireSupabase().storage.from('public-page-media')
  const { data, error } = await bucket.upload(path, file, {
    cacheControl: '3600',
    upsert: false,
  })
  if (error) throw error

  return bucket.getPublicUrl(data.path).data.publicUrl
}
