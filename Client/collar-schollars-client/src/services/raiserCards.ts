import { legacyRaiserImages, defaultRaiserImage } from '@/assets/data/legacyRaiserImages'
import type { RaiserCard, RaiserCardRecord } from '@/types/app'
import { requireSupabase } from '@/lib/supabase'

export const MAX_RAISER_BIO_LENGTH = 1000

const cardColumns =
  'id,legacy_key,raiser_user_id,raisers_name,dog_name,date_label,bio,photo_path,instagram_url,facebook_url,category,sort_order,published'

function toRaiserCard(record: RaiserCardRecord): RaiserCard {
  const imageSrc = record.photo_path
    ? requireSupabase().storage.from('raiser-photos').getPublicUrl(record.photo_path).data.publicUrl
    : ((record.legacy_key ? legacyRaiserImages[record.legacy_key] : undefined) ??
      defaultRaiserImage)

  return { ...record, imageSrc }
}

export async function listPublicRaiserCards() {
  const { data, error } = await requireSupabase()
    .from('raiser_cards')
    .select(cardColumns)
    .eq('published', true)
    .order('category')
    .order('sort_order')
    .order('dog_name')

  if (error) throw error
  return (data as RaiserCardRecord[]).map(toRaiserCard)
}

export async function listAllRaiserCards() {
  const { data, error } = await requireSupabase()
    .from('raiser_cards')
    .select(cardColumns)
    .order('category')
    .order('sort_order')
    .order('dog_name')

  if (error) throw error
  return (data as RaiserCardRecord[]).map(toRaiserCard)
}

export type RaiserCardInput = Omit<
  RaiserCardRecord,
  'id' | 'legacy_key' | 'photo_path' | 'published'
> & {
  photo_path: string | null
  published: boolean
}

export async function saveRaiserCard(input: RaiserCardInput, id?: string) {
  const client = requireSupabase()
  const query = id
    ? client.from('raiser_cards').update(input).eq('id', id)
    : client.from('raiser_cards').insert(input)
  const { data, error } = await query.select(cardColumns).single()

  if (error) throw error
  return toRaiserCard(data as RaiserCardRecord)
}

export async function uploadRaiserPhoto(file: File) {
  if (!['image/jpeg', 'image/png', 'image/webp'].includes(file.type)) {
    throw new Error('Choose a JPEG, PNG, or WebP image.')
  }
  if (!file.size || file.size > 10 * 1024 * 1024) {
    throw new Error('Images must be larger than 0 bytes and no more than 10 MB.')
  }

  const extension = file.type === 'image/jpeg' ? 'jpg' : file.type.split('/')[1]
  const path = `${crypto.randomUUID()}.${extension}`
  const { error } = await requireSupabase()
    .storage.from('raiser-photos')
    .upload(path, file, { cacheControl: '3600', upsert: false })

  if (error) throw error
  return path
}

export async function deleteRaiserPhoto(path: string) {
  const { error } = await requireSupabase().storage.from('raiser-photos').remove([path])
  if (error) throw error
}
