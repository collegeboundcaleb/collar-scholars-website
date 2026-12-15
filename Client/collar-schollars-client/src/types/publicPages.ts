export type PublicPageSlug = 'home' | 'involved' | 'events' | 'raisers' | 'support'

export interface PublicPageButton {
  id: string
  label: string
  url: string
}

export interface PublicPageSection {
  id: string
  title: string
  body: string
  imageUrl: string
  buttons: PublicPageButton[]
}

export interface HomePageRole {
  id: string
  title: string
  description: string
}

export interface HomePageContent {
  heroTitle: string
  heroSubtitle: string
  heroImageUrl: string
  heroButtons: PublicPageButton[]
  aboutTitle: string
  aboutIntro: string
  aboutImageUrl: string
  aboutPhotoCaption: string
  aboutSubheading: string
  aboutRoles: HomePageRole[]
  aboutClosing: string
}

export interface PublicPageContent {
  eyebrow: string
  title: string
  description: string
  calendarUrl: string
  mainImageUrl: string
  mainButtons: PublicPageButton[]
  sections: PublicPageSection[]
  home?: HomePageContent
}
