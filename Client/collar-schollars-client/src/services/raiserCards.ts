import { legacyRaiserImages, defaultRaiserImage } from '@/assets/data/legacyRaiserImages'
import { requireSafeHttpUrl } from '@/lib/safeUrls'
import type { RaiserCard, RaiserCardRecord } from '@/types/app'
import { requireSupabase } from '@/lib/supabase'

export const MAX_RAISER_BIO_LENGTH = 1000

const cardColumns =
  'id,legacy_key,raiser_user_id,raisers_name,dog_name,date_label,bio,photo_path,instagram_url,facebook_url,category,sort_order,published'

function toRaiserCard(record: RaiserCardRecord, raiserUserIds: string[] = []): RaiserCard {
  const imageSrc = record.photo_path
    ? requireSupabase().storage.from('raiser-photos').getPublicUrl(record.photo_path).data.publicUrl
    : ((record.legacy_key ? legacyRaiserImages[record.legacy_key] : undefined) ??
      defaultRaiserImage)

  return { ...record, imageSrc, raiser_user_ids: raiserUserIds }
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
  return (data as RaiserCardRecord[]).map((record) => toRaiserCard(record))
}

export async function listAllRaiserCards(includeAlumniRaiserIds = false) {
  const { data, error } = await requireSupabase()
    .from('raiser_cards')
    .select(cardColumns)
    .order('category')
    .order('sort_order')
    .order('dog_name')

  if (error) throw error
  const records = data as RaiserCardRecord[]
  if (!includeAlumniRaiserIds || records.length === 0) {
    return records.map((record) => toRaiserCard(record))
  }

  const alumniCards = records.filter((record) => record.category === 'alumni')
  if (alumniCards.length === 0) {
    return records.map((record) => toRaiserCard(record))
  }

  const { data: assignments, error: assignmentsError } = await requireSupabase()
    .from('raiser_card_raisers')
    .select('card_id,user_id')
    .in('card_id', alumniCards.map((record) => record.id))
  if (assignmentsError) throw assignmentsError

  const userIdsByCard = new Map<string, string[]>()
  for (const assignment of assignments) {
    const userIds = userIdsByCard.get(assignment.card_id) ?? []
    userIds.push(assignment.user_id)
    userIdsByCard.set(assignment.card_id, userIds)
  }

  return records.map((record) =>
    toRaiserCard(
      record,
      record.category === 'alumni'
        ? (userIdsByCard.get(record.id) ??
            (record.raiser_user_id ? [record.raiser_user_id] : []))
        : [],
    ),
  )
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
  const safeInput = {
    ...input,
    instagram_url: requireSafeHttpUrl(input.instagram_url, 'Instagram link'),
    facebook_url: requireSafeHttpUrl(input.facebook_url, 'Facebook link'),
  }
  const query = id
    ? client.from('raiser_cards').update(safeInput).eq('id', id)
    : client.from('raiser_cards').insert(safeInput)
  const { data, error } = await query.select(cardColumns).single()

  if (error) throw error
  return toRaiserCard(data as RaiserCardRecord)
}

export async function saveAlumniCardRaisers(cardId: string, raiserUserIds: string[]) {
  const { error } = await requireSupabase().rpc('replace_alumni_card_raisers', {
    p_card_id: cardId,
    p_raiser_user_ids: raiserUserIds,
  })
  if (error) throw error
}

export async function uploadRaiserPhoto(
  file: File,
  options?: { raiserUserId?: string; replacePath?: string },
) {
  if (!['image/jpeg', 'image/png', 'image/webp'].includes(file.type)) {
    throw new Error('Choose a JPEG, PNG, or WebP image.')
  }
  if (!file.size || file.size > 10 * 1024 * 1024) {
    throw new Error('Images must be larger than 0 bytes and no more than 10 MB.')
  }
  if (options?.raiserUserId === '') {
    throw new Error('Sign in again before uploading a card photo.')
  }

  const extension = file.type === 'image/jpeg' ? 'jpg' : file.type.split('/')[1]
  const path =
    options?.replacePath ??
    `${options?.raiserUserId ? `${options.raiserUserId}/` : ''}${crypto.randomUUID()}.${extension}`
  const upsert = Boolean(options?.replacePath)
  const { error } = await requireSupabase()
    .storage.from('raiser-photos')
    .upload(path, file, { cacheControl: upsert ? '0' : '3600', upsert })

  if (error) throw error
  return path
}

export async function deleteRaiserPhoto(path: string) {
  const { error } = await requireSupabase().storage.from('raiser-photos').remove([path])
  if (error) throw error
}
