<script setup lang="ts">
import { computed, onMounted, reactive, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { authUser, refreshProfile } from '@/lib/auth'
import { requireSupabase } from '@/lib/supabase'
import { useDisplay } from 'vuetify'
import type { AppRole, MemberAccount, Profile, RaiserCard } from '@/types/app'
import {
  deleteRaiserPhoto,
  listAllRaiserCards,
  MAX_RAISER_BIO_LENGTH,
  saveAlumniCardRaisers,
  saveRaiserCard,
  uploadRaiserPhoto,
  type RaiserCardInput,
} from '@/services/raiserCards'
import { listManagedDogs, saveManagedDog } from '@/services/dogs'
import {
  downloadDogSitterSheet,
  listDogSitterSheetIds,
  uploadDogSitterSheet,
} from '@/services/sitterSheets'

type OfficerTab = 'cards' | 'members' | 'dogs'
const route = useRoute()
const profilesPerPage = 10
const tab = ref<OfficerTab>(
  route.query.tab === 'dogs' ? 'dogs' : route.query.tab === 'members' ? 'members' : 'cards',
)
const router = useRouter()
const cards = ref<RaiserCard[]>([])
const profiles = ref<MemberAccount[]>([])
const profileSearch = ref('')
const archivedMemberView = ref(false)
const memberPage = ref(1)
const memberSort = ref<'last_visited' | 'name'>('last_visited')
const memberSortDescending = ref(true)
const updatingProfileId = ref<string | null>(null)
const memberNameDialogOpen = ref(false)
const editingMemberProfile = ref<MemberAccount | null>(null)
const memberFirstName = ref('')
const memberLastName = ref('')
const memberNameError = ref('')
const savingMemberName = ref(false)
const managedDogs = ref<Awaited<ReturnType<typeof listManagedDogs>>>([])
const dogs = ref<Awaited<ReturnType<typeof listManagedDogs>>>([])
const roleChanges = reactive<Record<string, AppRole>>({})
const loading = ref(false)
const saving = ref(false)
const errorMessage = ref('')
const successMessage = ref('')
const photoFile = ref<File | null>(null)
const previewUrl = ref('')
const editingCardId = ref<string | null>(null)
const cardRaiserUserIds = ref<string[]>([])
const sitterSheetDogIds = ref(new Set<string>())
const sitterSheetFiles = reactive<Record<string, File | null>>({})
const uploadingSitterSheetDogId = ref<string | null>(null)
const downloadingSitterSheetDogId = ref<string | null>(null)
const sitterSheetError = ref('')
const sitterSheetNotice = ref('')
const { width } = useDisplay()
const isDesktop = computed(() => width.value > 900)
const directoryPageSize = 6
const cardSearch = ref('')
const dogSearch = ref('')
const cardPage = ref(1)
const dogPage = ref(1)
const dogForm = reactive({
  id: null as string | null,
  name: '',
  active: true,
  raiser_user_ids: [] as string[],
})

function emptyCard(): RaiserCardInput {
  return {
    raiser_user_id: null,
    raisers_name: '',
    dog_name: '',
    date_label: '',
    bio: '',
    instagram_url: null,
    facebook_url: null,
    category: 'current',
    sort_order: 10,
    photo_path: null,
    published: true,
  }
}

const cardForm = reactive<RaiserCardInput>(emptyCard())
const filteredCards = computed(() => {
  const query = cardSearch.value.trim().toLowerCase()
  return cards.value
    .filter(
      (card) =>
        !query ||
        `${card.dog_name} ${card.raisers_name}`.toLowerCase().includes(query),
    )
    .sort(
      (left, right) =>
        Number(right.category === 'current') - Number(left.category === 'current') ||
        left.sort_order - right.sort_order ||
        left.dog_name.localeCompare(right.dog_name, undefined, { sensitivity: 'base' }) ||
        left.raisers_name.localeCompare(right.raisers_name, undefined, { sensitivity: 'base' }),
    )
})
const filteredDogs = computed(() => {
  const query = dogSearch.value.trim().toLowerCase()
  return dogs.value
    .filter((dog) => !query || dog.name.toLowerCase().includes(query))
    .sort(
      (left, right) =>
        Number(right.active) - Number(left.active) ||
        left.name.localeCompare(right.name, undefined, { sensitivity: 'base' }),
    )
})
const cardPageCount = computed(() =>
  Math.max(1, Math.ceil(filteredCards.value.length / directoryPageSize)),
)
const dogPageCount = computed(() =>
  Math.max(1, Math.ceil(filteredDogs.value.length / directoryPageSize)),
)
const displayedCards = computed(() =>
  isDesktop.value
    ? filteredCards.value.slice(
        (cardPage.value - 1) * directoryPageSize,
        cardPage.value * directoryPageSize,
      )
    : filteredCards.value,
)
const displayedDogs = computed(() =>
  isDesktop.value
    ? filteredDogs.value.slice(
        (dogPage.value - 1) * directoryPageSize,
        dogPage.value * directoryPageSize,
      )
    : filteredDogs.value,
)
const cardRangeStart = computed(
  () => (filteredCards.value.length ? (cardPage.value - 1) * directoryPageSize + 1 : 0),
)
const cardRangeEnd = computed(() =>
  Math.min(cardPage.value * directoryPageSize, filteredCards.value.length),
)
const dogRangeStart = computed(
  () => (filteredDogs.value.length ? (dogPage.value - 1) * directoryPageSize + 1 : 0),
)
const dogRangeEnd = computed(() =>
  Math.min(dogPage.value * directoryPageSize, filteredDogs.value.length),
)

watch([cardSearch, dogSearch, isDesktop], () => {
  cardPage.value = 1
  dogPage.value = 1
})
watch(cardPageCount, (pageCount) => {
  if (cardPage.value > pageCount) cardPage.value = pageCount
})
watch(dogPageCount, (pageCount) => {
  if (dogPage.value > pageCount) dogPage.value = pageCount
})

const filteredProfiles = computed(() => {
  const query = profileSearch.value.trim().toLowerCase()
  const visibleProfiles = profiles.value.filter(
    (profile) => isProfileArchived(profile) === archivedMemberView.value,
  )

  return visibleProfiles
    .filter(
      (profile) =>
        !query || `${profile.display_name ?? ''} ${profile.email}`.toLowerCase().includes(query),
    )
    .sort((left, right) => compareProfiles(left, right))
})
const archivedProfileCount = computed(
  () => profiles.value.filter((profile) => isProfileArchived(profile)).length,
)
const pagedProfiles = computed(() =>
  filteredProfiles.value.slice(
    (memberPage.value - 1) * profilesPerPage,
    memberPage.value * profilesPerPage,
  ),
)
const memberPageCount = computed(() =>
  Math.max(1, Math.ceil(filteredProfiles.value.length / profilesPerPage)),
)
const firstVisibleMember = computed(
  () => (filteredProfiles.value.length ? (memberPage.value - 1) * profilesPerPage + 1 : 0),
)
const lastVisibleMember = computed(() =>
  Math.min(memberPage.value * profilesPerPage, filteredProfiles.value.length),
)
const raiserOptions = computed(() =>
  profiles.value
    .filter((profile) => profile.role === 'raiser')
    .map((profile) => ({
      title: profile.display_name || profile.email,
      value: profile.user_id,
    })),
)

watch([profileSearch, archivedMemberView, memberSort, memberSortDescending], () => {
  memberPage.value = 1
})

async function loadCards() {
  cards.value = await listAllRaiserCards(true)
}

async function loadProfiles() {
  const { data, error } = await requireSupabase()
    .from('profiles')
    .select(
      'user_id,email,display_name,role,created_at,last_visited_at,archived_at,archive_reason,archive_exempt_until',
    )
  if (error) throw error

  profiles.value = data as MemberAccount[]
  for (const profile of profiles.value) {
    roleChanges[profile.user_id] = profile.role
  }
}

function isProfileArchived(profile: MemberAccount) {
  if (profile.role === 'master') return false
  if (profile.archived_at) return true

  const activityBaseline = Math.max(
    new Date(profile.last_visited_at ?? profile.created_at).getTime(),
    profile.archive_exempt_until ? new Date(profile.archive_exempt_until).getTime() : 0,
  )
  return activityBaseline <= Date.now() - 30 * 24 * 60 * 60 * 1000
}

function compareProfiles(left: MemberAccount, right: MemberAccount) {
  if (memberSort.value === 'name') {
    const nameOrder = (left.display_name || left.email).localeCompare(
      right.display_name || right.email,
      undefined,
      { sensitivity: 'base' },
    )
    return memberSortDescending.value ? -nameOrder : nameOrder
  }

  const leftVisited = left.last_visited_at ? new Date(left.last_visited_at).getTime() : null
  const rightVisited = right.last_visited_at ? new Date(right.last_visited_at).getTime() : null
  if (leftVisited === null && rightVisited !== null) return 1
  if (leftVisited !== null && rightVisited === null) return -1
  if (leftVisited === null || rightVisited === null) {
    return (left.display_name || left.email).localeCompare(right.display_name || right.email)
  }
  const visitOrder = memberSortDescending.value
    ? rightVisited - leftVisited
    : leftVisited - rightVisited
  return visitOrder || left.email.localeCompare(right.email)
}

function sortMembersBy(key: 'last_visited' | 'name') {
  if (memberSort.value === key) {
    memberSortDescending.value = !memberSortDescending.value
  } else {
    memberSort.value = key
    memberSortDescending.value = key === 'last_visited'
  }
}

function profileSortIcon(key: 'last_visited' | 'name') {
  if (memberSort.value !== key) return 'mdi-swap-vertical'
  return memberSortDescending.value ? 'mdi-sort-descending' : 'mdi-sort-ascending'
}

function formatLastVisited(lastVisitedAt: string | null) {
  if (!lastVisitedAt) return 'Never signed in'
  return new Intl.DateTimeFormat('en-US', {
    month: 'short',
    day: 'numeric',
    year: 'numeric',
    hour: 'numeric',
    minute: '2-digit',
    timeZone: 'America/Chicago',
  }).format(new Date(lastVisitedAt))
}

function archiveReasonLabel(profile: MemberAccount) {
  return profile.archive_reason === 'manual'
    ? 'Archived by an officer'
    : 'Archived after 30 days inactive'
}

async function setProfileArchiveStatus(profile: MemberAccount, archived: boolean) {
  if (
    archived &&
    !window.confirm(
      `Archive ${profile.display_name || profile.email}? This keeps their role and dog assignments unchanged.`,
    )
  ) {
    return
  }

  errorMessage.value = ''
  successMessage.value = ''
  updatingProfileId.value = profile.user_id
  try {
    const { error } = await requireSupabase().rpc('set_profile_archive_status', {
      p_user_id: profile.user_id,
      p_archived: archived,
    })
    if (error) throw error
    await loadProfiles()
    memberPage.value = 1
    successMessage.value = archived
      ? `${profile.display_name || profile.email} was archived.`
      : `${profile.display_name || profile.email} was reinstated.`
  } catch (error) {
    errorMessage.value =
      error instanceof Error ? error.message : 'Could not update this account’s archive status.'
  } finally {
    updatingProfileId.value = null
  }
}

function openMemberNameDialog(profile: MemberAccount) {
  const [firstName = '', ...lastNames] = profile.display_name.trim().split(/\s+/)
  editingMemberProfile.value = profile
  memberFirstName.value = firstName
  memberLastName.value = lastNames.join(' ')
  memberNameError.value = ''
  memberNameDialogOpen.value = true
}

async function saveMemberName() {
  const profile = editingMemberProfile.value
  if (!profile) return

  const firstName = memberFirstName.value.trim()
  const lastName = memberLastName.value.trim()
  const displayName = [firstName, lastName].filter(Boolean).join(' ')
  memberNameError.value = ''
  if (!firstName) {
    memberNameError.value = 'First name is required.'
    return
  }
  if (displayName.length > 80) {
    memberNameError.value = 'Keep the first and last name to 80 characters or fewer.'
    return
  }
  if (displayName === profile.display_name) {
    memberNameDialogOpen.value = false
    return
  }

  savingMemberName.value = true
  try {
    const { error } = await requireSupabase().rpc('set_member_display_name', {
      p_user_id: profile.user_id,
      p_first_name: firstName,
      p_last_name: lastName || null,
    })
    if (error) throw error
    await loadProfiles()
    memberNameDialogOpen.value = false
    successMessage.value = `Updated the displayed name for ${profile.email}.`
  } catch (error) {
    memberNameError.value =
      error instanceof Error ? error.message : 'Could not update this member’s name.'
  } finally {
    savingMemberName.value = false
  }
}

async function loadDogs() {
  const nextDogs = await listManagedDogs()
  dogs.value = nextDogs
  managedDogs.value = nextDogs
  sitterSheetError.value = ''
  sitterSheetDogIds.value = new Set()
  try {
    sitterSheetDogIds.value = await listDogSitterSheetIds(nextDogs.map((dog) => dog.id))
  } catch (error) {
    sitterSheetError.value =
      error instanceof Error ? error.message : 'Could not load sitter sheet files.'
  }
}

async function uploadSitterSheet(dog: (typeof dogs.value)[number]) {
  const file = sitterSheetFiles[dog.id]
  if (!file) return

  sitterSheetError.value = ''
  sitterSheetNotice.value = ''
  uploadingSitterSheetDogId.value = dog.id
  try {
    await uploadDogSitterSheet(dog.id, file)
    sitterSheetDogIds.value = new Set([...sitterSheetDogIds.value, dog.id])
    sitterSheetFiles[dog.id] = null
    sitterSheetNotice.value = `${dog.name}'s sitter sheet was uploaded. The previous sheet has been replaced.`
  } catch (error) {
    sitterSheetError.value =
      error instanceof Error ? error.message : `Could not upload ${dog.name}'s sitter sheet.`
  } finally {
    uploadingSitterSheetDogId.value = null
  }
}

async function downloadSitterSheet(dog: (typeof dogs.value)[number]) {
  sitterSheetError.value = ''
  downloadingSitterSheetDogId.value = dog.id
  try {
    const file = await downloadDogSitterSheet(dog.id)
    const url = URL.createObjectURL(file)
    const link = document.createElement('a')
    link.href = url
    link.download = `${dog.name} sitter sheet.pdf`
    document.body.append(link)
    link.click()
    link.remove()
    window.setTimeout(() => URL.revokeObjectURL(url), 1000)
  } catch (error) {
    sitterSheetError.value =
      error instanceof Error ? error.message : `Could not download ${dog.name}'s sitter sheet.`
  } finally {
    downloadingSitterSheetDogId.value = null
  }
}

async function loadDashboard() {
  loading.value = true
  errorMessage.value = ''
  try {
    await Promise.all([loadCards(), loadProfiles(), loadDogs()])
  } catch (error) {
    errorMessage.value =
      error instanceof Error ? error.message : 'Could not load the officer dashboard.'
  } finally {
    loading.value = false
  }
}

function resetDogForm() {
  Object.assign(dogForm, { id: null, name: '', active: true, raiser_user_ids: [] })
}

function editDog(dog: (typeof dogs.value)[number]) {
  Object.assign(dogForm, {
    id: dog.id,
    name: dog.name,
    active: dog.active,
    raiser_user_ids: [...dog.raiser_user_ids],
  })
  tab.value = 'dogs'
}

async function saveDog() {
  errorMessage.value = ''
  successMessage.value = ''
  if (!dogForm.name.trim()) {
    errorMessage.value = "Enter the dog's name."
    return
  }
  saving.value = true
  let dogSaved = false
  const previousDogName =
    dogs.value.find((dog) => dog.id === dogForm.id)?.name ?? dogForm.name.trim()
  try {
    await saveManagedDog({
      id: dogForm.id,
      name: dogForm.name,
      active: dogForm.active,
      raiserUserIds: dogForm.raiser_user_ids,
    })
    dogSaved = true
    await loadCards()
    await syncDogRaiserCard(dogForm.name, dogForm.raiser_user_ids, previousDogName)
    successMessage.value = `${dogForm.name.trim()} saved with ${dogForm.raiser_user_ids.length} assigned Raiser(s).`
    resetDogForm()
    await loadDogs()
  } catch (error) {
    const message = error instanceof Error ? error.message : 'Could not save this dog.'
    errorMessage.value = dogSaved
      ? `Dog assignments were saved, but the public card could not be updated: ${message}`
      : message
  } finally {
    saving.value = false
  }
}

function resetForm() {
  Object.assign(cardForm, emptyCard())
  editingCardId.value = null
  cardRaiserUserIds.value = []
  photoFile.value = null
  if (previewUrl.value) URL.revokeObjectURL(previewUrl.value)
  previewUrl.value = ''
}

function editCard(card: RaiserCard) {
  Object.assign(cardForm, {
    raiser_user_id: card.raiser_user_id,
    raisers_name: card.raisers_name,
    dog_name: card.dog_name,
    date_label: card.date_label,
    bio: card.bio,
    instagram_url: card.instagram_url,
    facebook_url: card.facebook_url,
    category: card.category,
    sort_order: card.sort_order,
    photo_path: card.photo_path,
    published: card.published,
  })
  const dog = managedDogs.value.find(
    (entry) => entry.name.trim().toLowerCase() === card.dog_name.trim().toLowerCase(),
  )
  cardRaiserUserIds.value = [
    ...(dog?.raiser_user_ids ??
      card.raiser_user_ids ??
      (card.raiser_user_id ? [card.raiser_user_id] : [])),
  ]
  if (card.category === 'current' && cardRaiserUserIds.value.length) {
    syncCardRaiserNames(cardRaiserUserIds.value)
  }
  editingCardId.value = card.id
  photoFile.value = null
  previewUrl.value = ''
  window.scrollTo({ top: 0, behavior: 'smooth' })
}

function handlePhotoChange(selection: File | File[] | null) {
  const file = Array.isArray(selection) ? (selection[0] ?? null) : selection
  photoFile.value = file
  if (previewUrl.value) URL.revokeObjectURL(previewUrl.value)
  previewUrl.value = file ? URL.createObjectURL(file) : ''
}

function normalizeOptionalUrl(value: string) {
  const trimmed = value.trim()
  return trimmed || null
}

function getRaiserNames(userIds: string[]) {
  return userIds
    .map(
      (userId) =>
        profiles.value.find((profile) => profile.user_id === userId)?.display_name.trim() ||
        'Raiser',
    )
    .join(' & ')
}

function syncCardRaiserNames(userIds: string[]) {
  cardRaiserUserIds.value = [...new Set(userIds)]
  cardForm.raiser_user_id = cardRaiserUserIds.value[0] ?? null
  if (cardRaiserUserIds.value.length) {
    cardForm.raisers_name = getRaiserNames(cardRaiserUserIds.value)
  }
}

function syncCardRaisersForDog(dogName: string | null) {
  const dog = managedDogs.value.find(
    (entry) => entry.name.trim().toLowerCase() === dogName?.trim().toLowerCase(),
  )
  syncCardRaiserNames(dog?.raiser_user_ids ?? [])
}

function handleCardCategoryChange() {
  syncCardRaisersForDog(cardForm.dog_name)
}

async function syncDogRaiserCard(
  dogName: string,
  userIds: string[],
  previousDogName = dogName,
) {
  const matchingCards = cards.value.filter((entry) =>
    [dogName, previousDogName].some(
      (name) => entry.dog_name.trim().toLowerCase() === name.trim().toLowerCase(),
    ),
  )
  const card =
    matchingCards.find((entry) => entry.category === 'current') ??
    matchingCards.find((entry) => entry.category === 'alumni')
  const raisersName = getRaiserNames(userIds)
  if (!card) return

  await saveRaiserCard(
    {
      raiser_user_id: userIds[0] ?? null,
      raisers_name: raisersName || card.raisers_name,
      dog_name: dogName.trim(),
      date_label: card.date_label,
      bio: card.bio,
      instagram_url: card.instagram_url,
      facebook_url: card.facebook_url,
      category: card.category,
      sort_order: card.sort_order,
      photo_path: card.photo_path,
      published: card.published,
    },
    card.id,
  )
  if (card.category === 'alumni') {
    await saveAlumniCardRaisers(card.id, userIds)
  }
  await loadCards()
}

async function saveCard() {
  errorMessage.value = ''
  successMessage.value = ''
  const isCurrentCard = cardForm.category === 'current'
  const assignmentDog = managedDogs.value.find(
    (dog) => dog.name.trim().toLowerCase() === cardForm.dog_name.trim().toLowerCase(),
  )
  if (isCurrentCard && !assignmentDog) {
    errorMessage.value = 'Select a dog from the managed dog list.'
    return
  }
  if (cardForm.bio.length > MAX_RAISER_BIO_LENGTH) {
    errorMessage.value = `Keep the biography to ${MAX_RAISER_BIO_LENGTH} characters or fewer.`
    return
  }
  saving.value = true
  let uploadedPhotoPath: string | null = null
  let cardSaved = false
  let assignmentsSaved = false
  const previousRaiserUserIds = assignmentDog ? [...assignmentDog.raiser_user_ids] : []
  const oldPhotoPath = cardForm.photo_path

  try {
    const selectedRaiserUserIds = [...cardRaiserUserIds.value]
    if (
      assignmentDog &&
      [...assignmentDog.raiser_user_ids].sort().join(',') !==
        [...selectedRaiserUserIds].sort().join(',')
    ) {
      await saveManagedDog({
        id: assignmentDog.id,
        name: assignmentDog.name,
        active: assignmentDog.active,
        raiserUserIds: selectedRaiserUserIds,
      })
      assignmentsSaved = true
    }

    const photoPath = photoFile.value
      ? await uploadRaiserPhoto(photoFile.value, {
          replacePath: cardForm.photo_path ?? undefined,
        })
      : cardForm.photo_path
    uploadedPhotoPath = photoFile.value ? photoPath : null
    const savedCard = await saveRaiserCard(
      {
        ...cardForm,
        raiser_user_id: isCurrentCard
          ? (selectedRaiserUserIds[0] ?? null)
          : (selectedRaiserUserIds[0] ?? null),
        instagram_url: normalizeOptionalUrl(cardForm.instagram_url ?? ''),
        facebook_url: normalizeOptionalUrl(cardForm.facebook_url ?? ''),
        photo_path: photoPath,
      },
      editingCardId.value ?? undefined,
    )
    cardSaved = true
    if (!isCurrentCard) {
      await saveAlumniCardRaisers(savedCard.id, selectedRaiserUserIds)
    }
    if (assignmentDog) assignmentDog.raiser_user_ids = selectedRaiserUserIds

    if (uploadedPhotoPath && oldPhotoPath && oldPhotoPath !== uploadedPhotoPath) {
      try {
        await deleteRaiserPhoto(oldPhotoPath)
      } catch {
        successMessage.value =
          'Card saved, but the previous photo could not be removed from storage.'
      }
    }

    await loadCards()
    if (!successMessage.value) successMessage.value = `${savedCard.dog_name}'s card was saved.`
    resetForm()
  } catch (error) {
    let message = error instanceof Error ? error.message : 'Could not save this raiser card.'
    if (cardSaved && cardForm.category === 'alumni') {
      message = `Card saved, but linked Raiser accounts could not be updated: ${message}`
    }
    if (assignmentsSaved && !cardSaved && assignmentDog) {
      try {
        await saveManagedDog({
          id: assignmentDog.id,
          name: assignmentDog.name,
          active: assignmentDog.active,
          raiserUserIds: previousRaiserUserIds,
        })
      } catch (rollbackError) {
        const rollbackMessage =
          rollbackError instanceof Error ? rollbackError.message : 'Unknown rollback error.'
        message = `${message} The Raiser assignments could not be restored: ${rollbackMessage}`
      }
    }
    if (uploadedPhotoPath && uploadedPhotoPath !== oldPhotoPath && !cardSaved) {
      try {
        await deleteRaiserPhoto(uploadedPhotoPath)
      } catch {
        errorMessage.value = `${message} The uploaded photo could not be cleaned up from storage.`
        saving.value = false
        return
      }
    }
    errorMessage.value = cardSaved ? `Card saved, but ${message}` : message
  } finally {
    saving.value = false
  }
}

async function deleteCard(card: RaiserCard) {
  if (!window.confirm(`Delete the public card for ${card.dog_name}?`)) return
  errorMessage.value = ''
  successMessage.value = ''
  let cardDeleted = false
  try {
    const { error } = await requireSupabase().from('raiser_cards').delete().eq('id', card.id)
    if (error) throw error
    cardDeleted = true
    if (editingCardId.value === card.id) resetForm()
    if (card.photo_path) {
      try {
        await deleteRaiserPhoto(card.photo_path)
      } catch {
        successMessage.value = `${card.dog_name}'s card was deleted, but its photo could not be removed from storage.`
      }
    }
    await loadCards()
    if (!successMessage.value) successMessage.value = `${card.dog_name}'s card was deleted.`
  } catch (error) {
    const message = error instanceof Error ? error.message : 'Could not delete this card.'
    errorMessage.value = cardDeleted ? `Card deleted, but ${message}` : message
  }
}

async function saveRole(profile: Profile) {
  errorMessage.value = ''
  successMessage.value = ''
  try {
    const { error } = await requireSupabase().rpc('set_profile_role', {
      p_user_id: profile.user_id,
      p_role: roleChanges[profile.user_id],
    })
    if (error) throw error
    profile.role = roleChanges[profile.user_id] ?? profile.role
    if (profile.user_id === authUser.value?.id) {
      await refreshProfile()
      if (profile.role !== 'master') await router.replace('/access-denied')
    }
    successMessage.value = `Updated access for ${profile.display_name || profile.email}.`
  } catch (error) {
    errorMessage.value =
      error instanceof Error ? error.message : "Could not update this account's role."
  }
}

onMounted(() => {
  void loadDashboard()
})
</script>

<template>
  <main class="officer-page">
    <v-container class="officer-container">
      <header class="page-header">
        <div>
          <p class="eyebrow">Master account</p>
          <h1>Officer tools</h1>
          <p>Manage account access and the public raiser directory.</p>
        </div>
        <div class="page-header-actions">
          <v-btn to="/portal" variant="text" prepend-icon="mdi-arrow-left">Back to portal</v-btn>
          <v-btn to="/sitter-signup" variant="outlined" rounded="pill">Open sitter sheet</v-btn>
        </div>
      </header>

      <v-alert v-if="errorMessage" type="error" variant="tonal" class="mb-5">
        {{ errorMessage }}
      </v-alert>
      <v-alert v-if="successMessage" type="success" variant="tonal" class="mb-5">
        {{ successMessage }}
      </v-alert>

      <v-dialog v-model="memberNameDialogOpen" max-width="460">
        <v-card rounded="xl">
          <form @submit.prevent="saveMemberName">
            <v-card-title class="pt-6 px-6">
              Edit {{ editingMemberProfile?.display_name || editingMemberProfile?.email }}’s name
            </v-card-title>
            <v-card-text class="px-6">
              <v-text-field
                v-model="memberFirstName"
                label="First name"
                variant="outlined"
                maxlength="80"
                counter="80"
                autofocus
                required
                :error-messages="memberNameError"
                @update:model-value="memberNameError = ''"
              />
              <v-text-field
                v-model="memberLastName"
                label="Last name (optional)"
                variant="outlined"
                maxlength="80"
                counter="80"
                @update:model-value="memberNameError = ''"
              />
            </v-card-text>
            <v-card-actions class="px-6 pb-5">
              <v-spacer />
              <v-btn variant="text" :disabled="savingMemberName" @click="memberNameDialogOpen = false">
                Cancel
              </v-btn>
              <v-btn type="submit" color="primary" :loading="savingMemberName">Save name</v-btn>
            </v-card-actions>
          </form>
        </v-card>
      </v-dialog>

      <v-tabs v-model="tab" color="primary" class="officer-tabs">
        <v-tab value="cards">Raiser cards</v-tab>
        <v-tab value="members">Members & roles</v-tab>
        <v-tab value="dogs">Dogs & Raisers</v-tab>
      </v-tabs>

      <v-window v-model="tab">
        <v-window-item value="cards">
          <section class="cards-layout">
            <v-card class="editor-card" elevation="0">
              <div class="section-heading">
                <div>
                  <h2>{{ editingCardId ? 'Edit raiser card' : 'Create a raiser card' }}</h2>
                  <p>Published cards appear on the public Raisers page.</p>
                </div>
                <v-btn v-if="editingCardId" variant="text" @click="resetForm">Cancel edit</v-btn>
              </div>

              <form class="card-form" @submit.prevent="saveCard">
                <div class="form-grid">
                  <v-text-field
                    v-model="cardForm.raisers_name"
                    label="Public display name(s)"
                    maxlength="120"
                    required
                    variant="outlined"
                  />
                  <v-select
                    v-model="cardForm.dog_name"
                    label="Dog name"
                    :items="managedDogs.map((dog) => ({ title: dog.name, value: dog.name }))"
                    hint="Add missing dogs under Dogs & Raisers."
                    persistent-hint
                    required
                    variant="outlined"
                    @update:model-value="syncCardRaisersForDog"
                  />
                  <v-text-field
                    v-model="cardForm.date_label"
                    label="Status or date"
                    maxlength="120"
                    variant="outlined"
                  />
                  <v-select
                    v-model="cardForm.category"
                    label="Card section"
                    :items="[
                      { title: 'Current raisers', value: 'current' },
                      { title: 'Alumni', value: 'alumni' },
                    ]"
                    variant="outlined"
                    @update:model-value="handleCardCategoryChange"
                  />
                  <v-select
                    v-if="cardForm.category === 'current'"
                    v-model="cardRaiserUserIds"
                    :items="raiserOptions"
                    label="Assigned Raiser accounts"
                    hint="Optional. Assigned Raisers can manage this dog's requests and edit this card."
                    persistent-hint
                    multiple
                    chips
                    closable-chips
                    clearable
                    variant="outlined"
                    @update:model-value="syncCardRaiserNames"
                  />
                  <v-select
                    v-else
                    v-model="cardRaiserUserIds"
                    label="Linked Raiser accounts"
                    :items="raiserOptions"
                    hint="Assigned Raisers can edit this Alumni card. Select one or more accounts, or leave this blank."
                    persistent-hint
                    multiple
                    chips
                    closable-chips
                    clearable
                    variant="outlined"
                    @update:model-value="syncCardRaiserNames"
                  />
                  <v-text-field
                    v-model.number="cardForm.sort_order"
                    label="Sort order"
                    type="number"
                    min="0"
                    hint="Lower numbers appear first within the selected card section. Use increments of 10."
                    persistent-hint
                    variant="outlined"
                  />
                  <v-file-input
                    label="Photo (JPEG, PNG, WebP; up to 10 MB)"
                    accept="image/jpeg,image/png,image/webp"
                    prepend-icon=""
                    prepend-inner-icon="mdi-image-plus"
                    variant="outlined"
                    @update:model-value="handlePhotoChange"
                  />
                  <v-text-field
                    v-model="cardForm.instagram_url"
                    label="Instagram URL"
                    type="url"
                    variant="outlined"
                  />
                  <v-text-field
                    v-model="cardForm.facebook_url"
                    label="Facebook URL"
                    type="url"
                    variant="outlined"
                  />
                </div>
                <v-textarea
                  v-model="cardForm.bio"
                  label="Biography"
                  :maxlength="MAX_RAISER_BIO_LENGTH"
                  rows="4"
                  :counter="MAX_RAISER_BIO_LENGTH"
                  :hint="`Up to ${MAX_RAISER_BIO_LENGTH} characters; longer bios scroll on the card.`"
                  variant="outlined"
                />
                <v-img
                  v-if="previewUrl || (editingCardId && cardForm.photo_path)"
                  :src="previewUrl || cards.find((card) => card.id === editingCardId)?.imageSrc"
                  alt="Raiser card photo preview"
                  max-height="240"
                  class="photo-preview"
                  cover
                />
                <div class="form-footer">
                  <v-checkbox
                    v-model="cardForm.published"
                    label="Show this card publicly"
                    hide-details
                    color="primary"
                  />
                  <v-btn type="submit" color="primary" rounded="pill" :loading="saving">
                    {{ editingCardId ? 'Save changes' : 'Create card' }}
                  </v-btn>
                </div>
              </form>
            </v-card>

            <section class="card-list-section">
              <div class="section-heading">
                <div>
                  <h2>Public directory</h2>
                  <p>{{ filteredCards.length }} of {{ cards.length }} raiser cards</p>
                </div>
                <v-btn variant="text" :loading="loading" @click="loadDashboard">Refresh</v-btn>
              </div>

              <div v-if="loading && !cards.length" class="empty-state">Loading cards…</div>
              <div v-else-if="!cards.length" class="empty-state">No raiser cards yet.</div>
              <template v-else>
                <v-text-field
                  v-model="cardSearch"
                  label="Search cards by dog or Raiser"
                  prepend-inner-icon="mdi-magnify"
                  clearable
                  hide-details
                  variant="outlined"
                  class="directory-search mb-4"
                />
                <div v-if="!filteredCards.length" class="empty-state">
                  No raiser cards match “{{ cardSearch.trim() }}”.
                </div>
                <template v-else>
                  <v-card
                    v-for="card in displayedCards"
                    :key="card.id"
                    class="directory-card"
                    elevation="0"
                  >
                    <v-img
                      :src="card.imageSrc"
                      :alt="card.dog_name"
                      width="72"
                      height="72"
                      cover
                      class="directory-image"
                    />
                    <div class="directory-copy">
                      <strong>{{ card.raisers_name }} & {{ card.dog_name }}</strong>
                      <span
                        >{{ card.category === 'current' ? 'Current raiser' : 'Alumni' }} ·
                        {{ card.date_label || 'No status' }}</span
                      >
                      <span v-if="!card.published" class="unpublished-label">
                        Hidden from public
                      </span>
                    </div>
                    <div class="directory-actions">
                      <v-btn
                        icon="mdi-pencil"
                        variant="text"
                        aria-label="Edit card"
                        @click="editCard(card)"
                      />
                      <v-btn
                        icon="mdi-delete-outline"
                        variant="text"
                        color="error"
                        aria-label="Delete card"
                        @click="deleteCard(card)"
                      />
                    </div>
                  </v-card>
                  <div v-if="isDesktop" class="directory-pagination">
                    <span>
                      Showing {{ cardRangeStart }}–{{ cardRangeEnd }} of {{ filteredCards.length }}
                    </span>
                    <v-pagination
                      v-if="cardPageCount > 1"
                      v-model="cardPage"
                      :length="cardPageCount"
                      :total-visible="5"
                      density="comfortable"
                      rounded="circle"
                    />
                  </div>
                </template>
              </template>
            </section>
          </section>
        </v-window-item>

        <v-window-item value="members">
          <section class="members-card">
            <div class="section-heading">
              <div>
                <h2>Account access</h2>
                <p>
                  New sign-ups start as General Members. Assign only the access each person needs.
                </p>
              </div>
              <v-btn variant="text" :loading="loading" @click="loadDashboard">Refresh</v-btn>
            </div>

            <div v-if="loading && !profiles.length" class="empty-state">Loading accounts…</div>
            <div v-else-if="!profiles.length" class="empty-state">No member accounts yet.</div>
            <div v-else>
              <div class="member-view-toolbar">
                <div>
                  <h3>{{ archivedMemberView ? 'Archived accounts' : 'Active accounts' }}</h3>
                  <p v-if="archivedMemberView">
                    Accounts are archived manually or after 30 days without a sign-in. Reinstating
                    does not change roles or dog assignments.
                  </p>
                  <p v-else>
                    Last visited updates during portal activity (at most every 15 minutes).
                    Accounts archive after 30 days of inactivity.
                  </p>
                </div>
                <v-btn
                  :prepend-icon="
                    archivedMemberView ? 'mdi-account-arrow-left' : 'mdi-archive-outline'
                  "
                  variant="outlined"
                  @click="archivedMemberView = !archivedMemberView"
                >
                  {{
                    archivedMemberView
                      ? 'Back to active accounts'
                      : `See archived (${archivedProfileCount})`
                  }}
                </v-btn>
              </div>

              <v-text-field
                v-model="profileSearch"
                label="Search accounts by name or email"
                prepend-inner-icon="mdi-magnify"
                clearable
                hide-details
                variant="outlined"
                class="profile-search mb-4"
              />
              <div v-if="!filteredProfiles.length" class="empty-state">
                {{
                  profileSearch.trim()
                    ? `No ${archivedMemberView ? 'archived' : 'active'} accounts match “${profileSearch.trim()}”.`
                    : `No ${archivedMemberView ? 'archived' : 'active'} accounts to show.`
                }}
              </div>
              <template v-else>
                <div class="profile-table">
                  <div class="profile-row profile-header">
                    <button
                      type="button"
                      class="profile-sort"
                      :aria-sort="
                        memberSort === 'name'
                          ? memberSortDescending
                            ? 'descending'
                            : 'ascending'
                          : 'none'
                      "
                      @click="sortMembersBy('name')"
                    >
                      Member <v-icon :icon="profileSortIcon('name')" size="small" />
                    </button>
                    <button
                      type="button"
                      class="profile-sort"
                      :aria-sort="
                        memberSort === 'last_visited'
                          ? memberSortDescending
                            ? 'descending'
                            : 'ascending'
                          : 'none'
                      "
                      @click="sortMembersBy('last_visited')"
                    >
                      Last visited <v-icon :icon="profileSortIcon('last_visited')" size="small" />
                    </button>
                    <span>Role</span>
                    <span>Actions</span>
                  </div>
                  <div
                    v-for="profile in pagedProfiles"
                    :key="profile.user_id"
                    class="profile-row"
                  >
                    <div class="profile-copy">
                      <div class="profile-display-name">
                        <strong>{{ profile.display_name || 'Member' }}</strong>
                        <v-btn
                          icon="mdi-pencil"
                          variant="text"
                          density="compact"
                          size="x-small"
                          :aria-label="`Edit name for ${profile.display_name || profile.email}`"
                          @click="openMemberNameDialog(profile)"
                        />
                      </div>
                      <span>{{ profile.email }}</span>
                      <span
                        v-if="
                          profile.email.toLowerCase() === 'sponsor.collarscholarsuark@gmail.com'
                        "
                      >
                        Protected primary Master
                      </span>
                    </div>
                    <div class="profile-last-visited">
                      <strong>{{ formatLastVisited(profile.last_visited_at) }}</strong>
                      <span v-if="archivedMemberView">{{ archiveReasonLabel(profile) }}</span>
                    </div>
                    <v-select
                      v-model="roleChanges[profile.user_id]"
                      :items="[
                        { title: 'Master', value: 'master' },
                        { title: 'Raiser', value: 'raiser' },
                        { title: 'Sitter', value: 'sitter' },
                        { title: 'General Member', value: 'member' },
                      ]"
                      density="compact"
                      hide-details
                      variant="outlined"
                      class="role-select"
                      :disabled="
                        profile.email.toLowerCase() === 'sponsor.collarscholarsuark@gmail.com'
                      "
                      :aria-label="`Role for ${profile.email}`"
                    />
                    <div class="member-actions">
                      <v-btn
                        color="primary"
                        variant="tonal"
                        rounded="pill"
                        :disabled="
                          roleChanges[profile.user_id] === profile.role ||
                          profile.email.toLowerCase() === 'sponsor.collarscholarsuark@gmail.com'
                        "
                        @click="saveRole(profile)"
                      >
                        Save role
                      </v-btn>
                      <v-btn
                        v-if="archivedMemberView"
                        color="primary"
                        variant="outlined"
                        rounded="pill"
                        :loading="updatingProfileId === profile.user_id"
                        :disabled="profile.role === 'master'"
                        @click="setProfileArchiveStatus(profile, false)"
                      >
                        Reinstate
                      </v-btn>
                      <v-btn
                        v-else
                        color="error"
                        variant="text"
                        rounded="pill"
                        :loading="updatingProfileId === profile.user_id"
                        :disabled="profile.role === 'master'"
                        @click="setProfileArchiveStatus(profile, true)"
                      >
                        Archive
                      </v-btn>
                    </div>
                  </div>
                </div>
                <div class="member-pagination">
                  <span>
                    Showing {{ firstVisibleMember }}–{{ lastVisibleMember }} of
                    {{ filteredProfiles.length }}
                  </span>
                  <v-pagination
                    v-if="memberPageCount > 1"
                    v-model="memberPage"
                    :length="memberPageCount"
                    :total-visible="5"
                    density="comfortable"
                    rounded="circle"
                  />
                </div>
              </template>
            </div>
          </section>
        </v-window-item>

        <v-window-item value="dogs">
          <section class="dogs-layout">
            <v-card class="editor-card" elevation="0">
              <div class="section-heading">
                <div>
                  <h2>
                    {{ dogForm.id ? 'Edit dog and Raisers' : 'Add a dog' }}
                  </h2>
                  <p>
                    Raiser assignments are optional. Assign one or more accounts to give Raisers
                    access to this dog's availability and requests.
                  </p>
                </div>
                <v-btn v-if="dogForm.id" variant="text" @click="resetDogForm">New dog</v-btn>
              </div>
              <form class="dog-form" @submit.prevent="saveDog">
                <v-text-field
                  v-model="dogForm.name"
                  label="Dog name"
                  maxlength="80"
                  required
                  variant="outlined"
                />
                <v-select
                  v-model="dogForm.raiser_user_ids"
                  :items="
                    profiles
                      .filter((profile) => profile.role === 'raiser')
                      .map((profile) => ({
                        title: profile.display_name || profile.email,
                        value: profile.user_id,
                      }))
                  "
                  label="Assigned Raiser accounts"
                  hint="Optional. Assigned Raisers can create availability and manage requests."
                  persistent-hint
                  multiple
                  chips
                  closable-chips
                  clearable
                  variant="outlined"
                />
                <v-switch
                  v-model="dogForm.active"
                  label="Active dog (shown in the Sitter Sheet)"
                  color="primary"
                  hide-details
                />
                <div class="form-footer">
                  <v-btn type="submit" color="primary" :loading="saving">
                    {{ dogForm.id ? 'Save dog' : 'Create dog' }}
                  </v-btn>
                </div>
              </form>
            </v-card>

            <section class="card-list-section">
              <div class="section-heading">
                <div>
                  <h2>Dogs</h2>
                  <p>
                    {{ dogs.filter((dog) => dog.active).length }} active · Manage each dog’s private
                    sitter sheet below.
                  </p>
                </div>
                <v-btn variant="text" :loading="loading" @click="loadDashboard">Refresh</v-btn>
              </div>
              <div v-if="loading && !dogs.length" class="empty-state">Loading dogs…</div>
              <div v-else-if="!dogs.length" class="empty-state">
                No dogs yet. Create a dog and optionally assign one or more Raiser accounts.
              </div>
              <template v-else>
                <v-text-field
                  v-model="dogSearch"
                  label="Search dogs by name"
                  prepend-inner-icon="mdi-magnify"
                  clearable
                  hide-details
                  variant="outlined"
                  class="directory-search mb-4"
                />
                <div v-if="!filteredDogs.length" class="empty-state">
                  No dogs match “{{ dogSearch.trim() }}”.
                </div>
              </template>
              <v-alert v-if="sitterSheetError" type="error" variant="tonal" class="mb-4">
                {{ sitterSheetError }}
              </v-alert>
              <v-alert v-if="sitterSheetNotice" type="success" variant="tonal" class="mb-4">
                {{ sitterSheetNotice }}
              </v-alert>
              <template v-if="filteredDogs.length">
                <v-card
                  v-for="dog in displayedDogs"
                  :key="dog.id"
                  class="directory-card dog-directory-card"
                  elevation="0"
                >
                  <div class="directory-copy">
                    <strong>{{ dog.name }}</strong>
                    <span>{{ dog.active ? 'Active' : 'Inactive' }}</span>
                    <span>
                      Raisers:
                      {{
                        dog.raiser_user_ids
                          .map(
                            (id) =>
                              profiles.find((profile) => profile.user_id === id)?.display_name ||
                              profiles.find((profile) => profile.user_id === id)?.email,
                          )
                          .filter(Boolean)
                          .join(', ') || 'None assigned'
                      }}
                    </span>
                  </div>
                  <div class="directory-actions">
                    <v-btn
                      :to="{ name: 'dog-feedback', params: { dogId: dog.id } }"
                      icon="mdi-clipboard-text"
                      variant="text"
                      :aria-label="`View ${dog.name} sitting feedback`"
                    />
                    <v-btn
                      icon="mdi-pencil"
                      variant="text"
                      :aria-label="`Edit ${dog.name}`"
                      @click="editDog(dog)"
                    />
                  </div>
                  <div class="sitter-sheet-admin">
                    <div class="sitter-sheet-admin-status">
                      <strong>Sitter sheet</strong>
                      <span>
                        {{
                          sitterSheetDogIds.has(dog.id)
                            ? 'Current PDF uploaded'
                            : 'No sheet uploaded'
                        }}
                      </span>
                    </div>
                    <v-file-input
                      v-model="sitterSheetFiles[dog.id]"
                      label="Choose PDF"
                      accept="application/pdf,.pdf"
                      :disabled="uploadingSitterSheetDogId !== null"
                      :hint="
                        sitterSheetDogIds.has(dog.id)
                          ? 'PDF only, up to 5 MB.'
                          : 'PDF only, up to 5 MB.'
                      "
                      persistent-hint
                      prepend-icon="mdi-file-pdf-box"
                      variant="outlined"
                      density="compact"
                      hide-details="auto"
                    />
                    <div class="sitter-sheet-admin-actions">
                      <v-btn
                        v-if="sitterSheetDogIds.has(dog.id)"
                        variant="text"
                        prepend-icon="mdi-download"
                        :loading="downloadingSitterSheetDogId === dog.id"
                        @click="downloadSitterSheet(dog)"
                      >
                        Download
                      </v-btn>
                      <v-btn
                        color="primary"
                        variant="tonal"
                        prepend-icon="mdi-upload"
                        :disabled="!sitterSheetFiles[dog.id] || uploadingSitterSheetDogId !== null"
                        :loading="uploadingSitterSheetDogId === dog.id"
                        @click="uploadSitterSheet(dog)"
                      >
                        {{ sitterSheetDogIds.has(dog.id) ? 'Replace sheet' : 'Upload sheet' }}
                      </v-btn>
                    </div>
                  </div>
                </v-card>
                <div v-if="isDesktop" class="directory-pagination">
                  <span>
                    Showing {{ dogRangeStart }}–{{ dogRangeEnd }} of {{ filteredDogs.length }}
                  </span>
                  <v-pagination
                    v-if="dogPageCount > 1"
                    v-model="dogPage"
                    :length="dogPageCount"
                    :total-visible="5"
                    density="comfortable"
                    rounded="circle"
                  />
                </div>
              </template>
            </section>
          </section>
        </v-window-item>
      </v-window>
    </v-container>
  </main>
</template>

<style scoped>
.officer-page {
  min-height: 75vh;
  padding: 48px 0 80px;
  background:
    radial-gradient(ellipse at 92% 0%, rgba(244, 201, 93, 0.12), transparent 30rem),
    var(--color-background);
}

.officer-container {
  max-width: 1180px !important;
}

.page-header,
.section-heading,
.form-footer {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 20px;
}

.page-header {
  margin-bottom: 30px;
}

.page-header-actions {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  justify-content: flex-end;
  gap: 8px;
}

.eyebrow {
  margin-bottom: 8px;
  color: var(--color-accent);
  font-size: 0.78rem;
  font-weight: 750;
  letter-spacing: 0.12em;
  text-transform: uppercase;
}

h1,
h2 {
  color: var(--color-heading);
  font-weight: 800;
  letter-spacing: -0.04em;
}

h1 {
  font-size: clamp(2.2rem, 5vw, 3rem);
}

.page-header p,
.section-heading p {
  margin-top: 6px;
  color: var(--color-muted);
}

.officer-tabs {
  margin-bottom: 22px;
}

.cards-layout {
  display: grid;
  grid-template-columns: minmax(0, 1.15fr) minmax(300px, 0.85fr);
  align-items: start;
  gap: 24px;
}

.dogs-layout {
  display: grid;
  grid-template-columns: minmax(0, 1fr) minmax(300px, 0.9fr);
  align-items: start;
  gap: 24px;
}

.dog-form {
  display: grid;
  gap: 8px;
}

.editor-card,
.members-card {
  padding: clamp(20px, 4vw, 30px);
  border: 1px solid var(--color-border);
  border-radius: 20px;
  background: #fff;
  box-shadow: var(--color-shadow);
}

.section-heading {
  align-items: flex-start;
  margin-bottom: 22px;
}

.section-heading h2 {
  font-size: 1.3rem;
}

.section-heading p {
  font-size: 0.92rem;
  line-height: 1.55;
}

.card-form {
  display: grid;
  gap: 4px;
}

.form-grid {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  column-gap: 14px;
  row-gap: 16px;
}

.photo-preview {
  margin: 4px 0 16px;
  border-radius: 12px;
}

.directory-card {
  display: flex;
  align-items: center;
  gap: 14px;
  margin-bottom: 12px;
  padding: 10px;
  border: 1px solid var(--color-border);
  border-radius: 14px;
  background: #fff;
}

.dog-directory-card {
  flex-wrap: wrap;
}

.sitter-sheet-admin {
  display: grid;
  width: 100%;
  grid-template-columns: minmax(130px, 0.8fr) minmax(200px, 1fr) auto;
  align-items: center;
  gap: 14px;
  padding-top: 14px;
  border-top: 1px solid var(--color-border);
}

.sitter-sheet-admin-status {
  display: grid;
  gap: 4px;
}

.sitter-sheet-admin-status strong {
  color: var(--color-heading);
}

.sitter-sheet-admin-status span {
  color: var(--color-muted);
  font-size: 0.82rem;
}

.sitter-sheet-admin-actions {
  display: flex;
  flex-wrap: wrap;
  justify-content: flex-end;
  gap: 6px;
}

.directory-image {
  flex: 0 0 auto;
  border-radius: 10px;
}

.directory-copy,
.profile-copy {
  display: grid;
  min-width: 0;
  gap: 4px;
}

.directory-copy strong,
.profile-copy strong {
  overflow: hidden;
  color: var(--color-heading);
  text-overflow: ellipsis;
  white-space: nowrap;
}

.profile-display-name {
  display: flex;
  min-width: 0;
  align-items: center;
  gap: 4px;
}

.profile-display-name strong {
  min-width: 0;
}

.profile-display-name :deep(.v-btn) {
  flex: 0 0 auto;
  color: var(--color-accent);
}

.directory-copy span,
.profile-copy span {
  overflow: hidden;
  color: var(--color-muted);
  font-size: 0.82rem;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.unpublished-label {
  color: #a45b08 !important;
  font-weight: 650;
}

.directory-actions {
  display: flex;
  flex: 0 0 auto;
  margin-left: auto;
}

.empty-state {
  padding: 28px 16px;
  color: var(--color-muted);
  text-align: center;
}

.directory-pagination {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  margin-top: 16px;
  color: var(--color-muted);
  font-size: 0.84rem;
}

.directory-pagination :deep(.v-pagination) {
  flex: 0 0 auto;
}

.profile-table {
  display: grid;
}

.member-view-toolbar,
.member-pagination {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 18px;
}

.member-view-toolbar {
  margin-bottom: 18px;
}

.member-view-toolbar h3 {
  color: var(--color-heading);
  font-size: 1.05rem;
  font-weight: 750;
}

.member-view-toolbar p {
  max-width: 720px;
  margin-top: 5px;
  color: var(--color-muted);
  font-size: 0.88rem;
  line-height: 1.5;
}

.member-pagination {
  margin-top: 14px;
  color: var(--color-muted);
  font-size: 0.84rem;
}

.profile-row {
  display: grid;
  grid-template-columns:
    minmax(190px, 1.3fr)
    minmax(175px, 0.95fr)
    minmax(145px, 0.8fr)
    minmax(205px, 1.2fr);
  align-items: center;
  gap: 16px;
  padding: 14px 0;
  border-bottom: 1px solid var(--color-border);
}

.profile-header {
  color: var(--color-muted);
  font-size: 0.78rem;
  font-weight: 750;
  letter-spacing: 0.08em;
  text-transform: uppercase;
}

.profile-sort {
  display: inline-flex;
  align-items: center;
  justify-self: start;
  gap: 4px;
  padding: 0;
  border: 0;
  background: transparent;
  color: inherit;
  cursor: pointer;
  font: inherit;
  letter-spacing: inherit;
  text-transform: inherit;
}

.profile-sort:hover {
  color: var(--color-heading);
}

.profile-last-visited {
  display: grid;
  min-width: 0;
  gap: 4px;
}

.profile-last-visited strong {
  color: var(--color-heading);
  font-size: 0.88rem;
  font-weight: 650;
}

.profile-last-visited span {
  color: var(--color-muted);
  font-size: 0.78rem;
}

.role-select {
  min-width: 0;
}

.member-actions {
  display: flex;
  flex-wrap: wrap;
  gap: 6px;
}

@media (max-width: 900px) {
  .cards-layout {
    grid-template-columns: 1fr;
  }

  .dogs-layout {
    grid-template-columns: 1fr;
  }

  .sitter-sheet-admin {
    grid-template-columns: minmax(120px, 0.7fr) minmax(180px, 1fr);
  }

  .sitter-sheet-admin-actions {
    grid-column: 1 / -1;
    justify-content: flex-start;
  }

  .profile-row {
    grid-template-columns: minmax(0, 1.2fr) minmax(150px, 0.8fr);
  }

  .profile-row > :nth-child(3) {
    grid-column: 1;
  }

  .profile-row > :nth-child(4) {
    grid-column: 2;
  }

  .profile-header {
    display: none;
  }
}

@media (max-width: 620px) {
  .page-header {
    align-items: flex-start;
    flex-direction: column;
  }

  .form-grid {
    grid-template-columns: 1fr;
  }

  .sitter-sheet-admin {
    grid-template-columns: 1fr;
  }

  .sitter-sheet-admin-actions {
    grid-column: auto;
  }

  .profile-row {
    grid-template-columns: minmax(0, 1fr);
  }

  .profile-row > :nth-child(3),
  .profile-row > :nth-child(4) {
    grid-column: auto;
  }

  .profile-header {
    display: none;
  }

  .member-view-toolbar,
  .member-pagination {
    align-items: flex-start;
    flex-direction: column;
  }

  .member-actions {
    display: grid;
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }

  .directory-card {
    gap: 9px;
  }

  .directory-actions {
    flex-direction: column;
  }
}
</style>
