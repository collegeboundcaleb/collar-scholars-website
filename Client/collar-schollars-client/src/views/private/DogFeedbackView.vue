<script setup lang="ts">
import { computed, reactive, ref, watch } from 'vue'
import { useRoute } from 'vue-router'
import QuarterHourDateTimeField from '@/components/common/QuarterHourDateTimeField.vue'
import {
  fromLocalDateTime,
  hasQuarterHourPrecision,
  toLocalDateTime,
} from '@/lib/centralTime'
import { authRole, authUser } from '@/lib/auth'
import {
  listDogsForFeedback,
  listManagedDogs,
  listRaiserProfiles,
  saveManagedDog,
  type RaiserProfileOption,
} from '@/services/dogs'
import {
  approveSitterFeedback,
  listSitterFeedback,
  updateSitterFeedbackTimeMaster,
} from '@/services/sitterFeedback'
import {
  deleteRaiserPhoto,
  listAllRaiserCards,
  MAX_RAISER_BIO_LENGTH,
  saveAlumniCardRaisers,
  saveRaiserCard,
  uploadRaiserPhoto,
  type RaiserCardInput,
} from '@/services/raiserCards'
import type { Dog, RaiserCard, SitterFeedback } from '@/types/app'

const route = useRoute()
const dogs = ref<Dog[]>([])
const feedback = ref<SitterFeedback[]>([])
const cards = ref<RaiserCard[]>([])
const raisers = ref<RaiserProfileOption[]>([])
const managedDogs = ref<Awaited<ReturnType<typeof listManagedDogs>>>([])
const loading = ref(true)
const saving = ref(false)
const errorMessage = ref('')
const successMessage = ref('')
const editDialog = ref(false)
const feedbackReviewDialog = ref(false)
const editingFeedback = ref<SitterFeedback | null>(null)
const feedbackReviewAction = ref<'approve' | 'master-edit'>('approve')
const photoFile = ref<File | null>(null)
const cardRaiserUserIds = ref<string[]>([])
const feedbackReviewForm = reactive({ startsAt: '', endsAt: '', adjustmentReason: '' })
const feedbackReviewTimesChanged = computed(() => {
  const entry = editingFeedback.value
  if (!entry) return false
  return (
    feedbackReviewForm.startsAt !== toLocalDateTime(entry.actual_start_at) ||
    feedbackReviewForm.endsAt !== toLocalDateTime(entry.actual_end_at)
  )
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
    sort_order: 0,
    photo_path: null,
    published: true,
  }
}

const cardForm = reactive<RaiserCardInput>(emptyCard())
const dogId = computed(() => {
  const value = route.params.dogId
  return typeof value === 'string' ? value : ''
})
const currentDog = computed(() => dogs.value.find((dog) => dog.id === dogId.value) ?? null)
const dogFeedback = computed(() =>
  feedback.value.filter((entry) => entry.dog_id === currentDog.value?.id),
)
const dogCards = computed(() =>
  currentDog.value
    ? cards.value.filter(
        (card) => card.dog_name.trim().toLowerCase() === currentDog.value?.name.toLowerCase(),
      )
    : [],
)
const currentCard = computed(
  () =>
    dogCards.value.find((card) => card.category === 'current') ??
    dogCards.value.find((card) => card.category === 'alumni') ??
    null,
)
const isMaster = computed(() => authRole.value === 'master')
const dogDirectorySections = computed(() =>
  isMaster.value
    ? [
        { title: 'Current dogs', dogs: dogs.value.filter((dog) => dog.active) },
        { title: 'Alumni', dogs: dogs.value.filter((dog) => !dog.active) },
      ]
    : [{ title: '', dogs: dogs.value }],
)
const canEditCard = computed(() => isMaster.value || Boolean(currentCard.value))
const roleDescription = computed(() =>
  isMaster.value
    ? 'Master access: view sitter feedback, approve forms, edit approved sitting times, and manage public cards.'
    : 'View feedback for your assigned dogs, approve submitted forms, and update public card details.',
)

function feedbackStatusLabel(entry: SitterFeedback) {
  if (entry.feedback_status === 'draft') return 'Draft'
  if (entry.feedback_status === 'submitted') return 'Awaiting approval'
  return 'Approved'
}

function dogListLabel(dog: Dog) {
  if (isMaster.value) return dog.active ? 'Current dog' : 'Alumni'
  return dog.active ? 'Active dog' : 'Archived dog'
}

async function loadData() {
  loading.value = true
  errorMessage.value = ''
  try {
    const role = authRole.value
    const userId = authUser.value?.id
    if (!role || !userId) throw new Error('Sign in to view dog feedback.')
    const [nextDogs, nextFeedback, nextCards, nextRaisers] = await Promise.all([
      listDogsForFeedback(role, userId),
      listSitterFeedback(dogId.value || undefined),
      listAllRaiserCards(),
      role === 'master' ? listRaiserProfiles() : Promise.resolve([]),
    ])
    const nextManagedDogs = role === 'master' ? await listManagedDogs() : []
    dogs.value = nextDogs
    feedback.value = nextFeedback
    cards.value = nextCards
    raisers.value = nextRaisers
    managedDogs.value = nextManagedDogs
    if (dogId.value && !nextDogs.some((dog) => dog.id === dogId.value)) {
      errorMessage.value = 'This dog is not available to your account.'
    }
  } catch (error) {
    errorMessage.value = error instanceof Error ? error.message : 'Could not load dog feedback.'
  } finally {
    loading.value = false
  }
}

function openCardEditor() {
  const card = currentCard.value
  if (!card && !isMaster.value) return
  const managedDog = managedDogs.value.find((dog) => dog.id === currentDog.value?.id)
  const assignedRaiserUserIds = managedDog?.raiser_user_ids ?? []
  Object.assign(
    cardForm,
    card
      ? {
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
        }
      : {
          ...emptyCard(),
          raiser_user_id: assignedRaiserUserIds[0] ?? null,
          raisers_name: getRaiserNames(assignedRaiserUserIds),
          dog_name: currentDog.value?.name ?? '',
        },
  )
  cardRaiserUserIds.value = isMaster.value ? [...assignedRaiserUserIds] : []
  photoFile.value = null
  errorMessage.value = ''
  successMessage.value = ''
  editDialog.value = true
}

function getRaiserNames(userIds: string[]) {
  return userIds
    .map(
      (userId) =>
        raisers.value.find((raiser) => raiser.user_id === userId)?.display_name.trim() || 'Raiser',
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

function handlePhotoChange(selection: File | File[] | null) {
  const file = Array.isArray(selection) ? (selection[0] ?? null) : selection
  photoFile.value = file
}

async function saveCard() {
  const card = currentCard.value
  if (!card && !isMaster.value) return
  errorMessage.value = ''
  successMessage.value = ''
  const assignmentDog = isMaster.value
    ? managedDogs.value.find((dog) => dog.id === currentDog.value?.id)
    : undefined
  if (isMaster.value && !assignmentDog) {
    errorMessage.value = 'Could not find this dog in the managed dog list.'
    return
  }
  if (cardForm.bio.length > MAX_RAISER_BIO_LENGTH) {
    errorMessage.value = `Keep the biography to ${MAX_RAISER_BIO_LENGTH} characters or fewer.`
    return
  }
  saving.value = true
  const oldPhotoPath = card?.photo_path ?? null
  let uploadedPhotoPath: string | null = null
  let cardSaved = false
  let assignmentsSaved = false
  const previousRaiserUserIds = assignmentDog ? [...assignmentDog.raiser_user_ids] : []
  let photoCleanupWarning = ''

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
      ? isMaster.value
        ? await uploadRaiserPhoto(photoFile.value, {
            replacePath: cardForm.photo_path ?? undefined,
          })
        : await uploadRaiserPhoto(photoFile.value, {
            raiserUserId: authUser.value?.id ?? '',
            replacePath: cardForm.photo_path ?? undefined,
          })
      : cardForm.photo_path
    uploadedPhotoPath = photoFile.value ? photoPath : null
    const savedCard = await saveRaiserCard(
      {
        ...cardForm,
        raiser_user_id: isMaster.value
          ? (selectedRaiserUserIds[0] ?? null)
          : cardForm.raiser_user_id,
        dog_name: card?.dog_name ?? currentDog.value?.name ?? cardForm.dog_name,
        category: card?.category ?? 'current',
        instagram_url: cardForm.instagram_url?.trim() || null,
        facebook_url: cardForm.facebook_url?.trim() || null,
        photo_path: photoPath,
      },
      card?.id,
    )
    cardSaved = true
    if (savedCard.category === 'alumni' && isMaster.value) {
      await saveAlumniCardRaisers(savedCard.id, selectedRaiserUserIds)
    }
    if (assignmentDog) assignmentDog.raiser_user_ids = selectedRaiserUserIds
    const canDeleteOldPhoto =
      isMaster.value ||
      Boolean(authUser.value?.id && oldPhotoPath?.startsWith(`${authUser.value.id}/`))
    if (
      uploadedPhotoPath &&
      oldPhotoPath &&
      oldPhotoPath !== uploadedPhotoPath &&
      canDeleteOldPhoto
    ) {
      try {
        await deleteRaiserPhoto(oldPhotoPath)
      } catch {
        photoCleanupWarning = ' The previous photo could not be removed from storage.'
      }
    }
    await loadData()
    editDialog.value = false
    successMessage.value = `${savedCard.dog_name}'s card was updated.${photoCleanupWarning}`
  } catch (error) {
    let message = error instanceof Error ? error.message : 'Could not update this dog’s card.'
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
    errorMessage.value = cardSaved ? `Card saved, but ${message}${photoCleanupWarning}` : message
  } finally {
    saving.value = false
  }
}

function formatSittingDateTime(value: string) {
  return new Intl.DateTimeFormat('en-US', {
    month: 'long',
    day: 'numeric',
    year: 'numeric',
    hour: 'numeric',
    minute: '2-digit',
    timeZone: 'America/Chicago',
  }).format(new Date(value))
}

function formatDoorwayBehavior(answers: string[]) {
  const waited = answers.find((answer) => answer === 'Yes' || answer === 'No')
  const bolted = answers.find(
    (answer) => answer === 'Yes, they bolted through' || answer === 'No, they did not bolt through',
  )
  if (waited && bolted) {
    return `Waited at doorways: ${waited}; Bolted through: ${bolted.startsWith('Yes') ? 'Yes' : 'No'}.`
  }
  return answers.join(', ')
}

function openFeedbackReview(entry: SitterFeedback) {
  if (entry.feedback_status !== 'submitted') return
  editingFeedback.value = entry
  feedbackReviewAction.value = 'approve'
  feedbackReviewForm.startsAt = toLocalDateTime(entry.actual_start_at)
  feedbackReviewForm.endsAt = toLocalDateTime(entry.actual_end_at)
  feedbackReviewForm.adjustmentReason = ''
  errorMessage.value = ''
  successMessage.value = ''
  feedbackReviewDialog.value = true
}

function openMasterTimeEditor(entry: SitterFeedback) {
  if (!isMaster.value || entry.feedback_status !== 'approved') return
  editingFeedback.value = entry
  feedbackReviewAction.value = 'master-edit'
  feedbackReviewForm.startsAt = toLocalDateTime(entry.actual_start_at)
  feedbackReviewForm.endsAt = toLocalDateTime(entry.actual_end_at)
  feedbackReviewForm.adjustmentReason = ''
  errorMessage.value = ''
  successMessage.value = ''
  feedbackReviewDialog.value = true
}

async function saveFeedbackReview() {
  const entry = editingFeedback.value
  if (!entry) return
  errorMessage.value = ''
  successMessage.value = ''
  saving.value = true
  try {
    const actualStartAt =
      feedbackReviewForm.startsAt === toLocalDateTime(entry.actual_start_at)
        ? entry.actual_start_at
        : fromLocalDateTime(feedbackReviewForm.startsAt)
    const actualEndAt =
      feedbackReviewForm.endsAt === toLocalDateTime(entry.actual_end_at)
        ? entry.actual_end_at
        : fromLocalDateTime(feedbackReviewForm.endsAt)
    const actualStart = new Date(actualStartAt).getTime()
    const actualEnd = new Date(actualEndAt).getTime()
    if (
      actualStart >= actualEnd ||
      actualStart > Date.now() ||
      actualEnd > Date.now() ||
      !hasQuarterHourPrecision(feedbackReviewForm.startsAt) ||
      !hasQuarterHourPrecision(feedbackReviewForm.endsAt)
    ) {
      throw new Error('Choose ended sitting times in 15-minute increments.')
    }

    if (feedbackReviewAction.value === 'approve') {
      const changed =
        new Date(actualStartAt).getTime() !== new Date(entry.actual_start_at).getTime() ||
        new Date(actualEndAt).getTime() !== new Date(entry.actual_end_at).getTime()
      if (authRole.value === 'raiser' && changed && !feedbackReviewForm.adjustmentReason.trim()) {
        throw new Error('Explain the time adjustment before approving.')
      }
      await approveSitterFeedback({
        feedbackId: entry.id,
        actualStartAt,
        actualEndAt,
        adjustmentReason: feedbackReviewForm.adjustmentReason,
      })
      successMessage.value = 'Feedback approved and sitting time recorded.'
    } else {
      await updateSitterFeedbackTimeMaster({
        feedbackId: entry.id,
        actualStartAt,
        actualEndAt,
      })
      successMessage.value = 'Approved sitting date and time updated.'
    }
    feedbackReviewDialog.value = false
    await loadData()
  } catch (error) {
    errorMessage.value =
      error instanceof Error ? error.message : 'Could not save the feedback review.'
  } finally {
    saving.value = false
  }
}

watch(
  dogId,
  () => {
    void loadData()
  },
  { immediate: true },
)

</script>

<template>
  <main class="dog-feedback-page">
    <v-container class="dog-feedback-container">
      <header class="page-header">
        <div>
          <p class="eyebrow">Collar Scholars · Dog records</p>
          <h1>{{ currentDog?.name || 'Dogs & sitter feedback' }}</h1>
          <p>{{ roleDescription }}</p>
        </div>
        <div class="page-header-actions">
          <v-btn
            v-if="isMaster"
            to="/portal"
            variant="text"
            prepend-icon="mdi-arrow-left"
          >
            Back to portal
          </v-btn>
          <v-btn
            v-if="currentDog"
            :to="{ name: 'dog-feedback' }"
            variant="outlined"
            rounded="pill"
          >
            All dogs
          </v-btn>
        </div>
      </header>

      <v-alert v-if="errorMessage" type="error" variant="tonal" class="mb-5">
        {{ errorMessage }}
      </v-alert>
      <v-alert v-if="successMessage" type="success" variant="tonal" class="mb-5">
        {{ successMessage }}
      </v-alert>

      <div v-if="loading" class="empty-state">Loading dog records…</div>
      <template v-else-if="!dogId">
        <div v-if="!dogs.length && !isMaster" class="empty-state">
          No dogs are assigned to your account.
        </div>
        <div v-else class="dog-sections">
          <section
            v-for="section in dogDirectorySections"
            :key="section.title || 'assigned-dogs'"
            class="dog-directory-section"
          >
            <header v-if="section.title" class="dog-section-heading">
              <h2>{{ section.title }}</h2>
              <span>{{ section.dogs.length }} {{ section.dogs.length === 1 ? 'dog' : 'dogs' }}</span>
            </header>
            <div v-if="section.dogs.length" class="dog-grid">
              <v-card
                v-for="dog in section.dogs"
                :key="dog.id"
                class="dog-card"
                :to="{ name: 'dog-feedback', params: { dogId: dog.id } }"
                variant="flat"
              >
                <div class="dog-card-copy">
                  <span class="eyebrow">{{ dogListLabel(dog) }}</span>
                  <h2>{{ dog.name }}</h2>
                  <p>
                    {{ feedback.filter((entry) => entry.dog_id === dog.id).length }}
                    sitter feedback form(s)
                  </p>
                </div>
                <v-icon icon="mdi-chevron-right" size="24" />
              </v-card>
            </div>
            <div v-else-if="isMaster" class="empty-state dog-section-empty">
              No {{ section.title === 'Alumni' ? 'alumni' : 'current' }} dogs to show.
            </div>
          </section>
        </div>
      </template>
      <template v-else-if="currentDog">
        <section class="dog-profile">
          <v-card class="profile-card" variant="flat">
            <v-img
              v-if="currentCard"
              :src="currentCard.imageSrc"
              :alt="`${currentDog.name} profile`"
              height="220"
              cover
            />
            <div class="profile-copy">
              <div class="profile-title">
                <div>
                  <p class="eyebrow">{{ currentCard?.date_label || 'Dog profile' }}</p>
                  <h2>{{ currentCard?.raisers_name || currentDog.name }}</h2>
                </div>
                <v-btn
                  v-if="canEditCard"
                  color="primary"
                  variant="tonal"
                  prepend-icon="mdi-pencil"
                  @click="openCardEditor"
                >
                  {{ currentCard ? 'Edit card' : 'Create card' }}
                </v-btn>
              </div>
              <p v-if="currentCard?.bio">{{ currentCard.bio }}</p>
              <p v-else class="muted-copy">No public profile details have been added yet.</p>
              <p class="muted-copy">{{ dogFeedback.length }} sitter feedback form(s)</p>
            </div>
          </v-card>
        </section>

        <section class="feedback-section">
          <div class="section-title">
            <div>
              <p class="eyebrow">Sitting records</p>
              <h2>Sitter feedback</h2>
            </div>
          </div>
          <div v-if="!dogFeedback.length" class="empty-state">
            No sitter feedback forms are available for {{ currentDog.name }} yet.
          </div>
          <v-expansion-panels v-else variant="accordion">
            <v-expansion-panel v-for="entry in dogFeedback" :key="entry.id">
              <v-expansion-panel-title>
                <div class="feedback-heading">
                  <strong>{{ entry.sitter_name }}</strong>
                  <span>
                    {{ formatSittingDateTime(entry.actual_start_at) }} –
                    {{ formatSittingDateTime(entry.actual_end_at) }} ·
                    {{ entry.volunteer_hours }} volunteer
                    hours · {{ feedbackStatusLabel(entry) }}
                  </span>
                </div>
              </v-expansion-panel-title>
              <v-expansion-panel-text>
                <div
                  v-if="entry.feedback_status === 'submitted' && (isMaster || authRole === 'raiser')"
                  class="feedback-admin-actions"
                >
                  <v-btn
                    color="primary"
                    variant="tonal"
                    prepend-icon="mdi-check"
                    @click="openFeedbackReview(entry)"
                  >
                    Review and approve
                  </v-btn>
                </div>
                <div
                  v-if="isMaster && entry.feedback_status === 'approved'"
                  class="feedback-admin-actions"
                >
                  <v-btn
                    variant="tonal"
                    prepend-icon="mdi-pencil"
                    @click="openMasterTimeEditor(entry)"
                  >
                    Edit approved date and time
                  </v-btn>
                </div>
                <p v-if="entry.feedback_status === 'draft'" class="muted-copy">
                  The sitter is still working on this draft. It is not available for Raiser review.
                </p>
                <p v-if="entry.feedback_status === 'approved'" class="muted-copy">
                  Approved by {{ entry.approved_by_name || 'a Raiser or Master' }}.
                </p>
                <v-alert
                  v-if="entry.raiser_adjustment_reason"
                  type="info"
                  variant="tonal"
                  class="mb-4"
                >
                  Time adjusted by {{ entry.raiser_adjusted_by_name || 'a Raiser' }} from
                  {{
                    formatSittingDateTime(
                      entry.submitted_start_at ?? entry.actual_start_at,
                    )
                  }}
                  –
                  {{
                    formatSittingDateTime(
                      entry.submitted_end_at ?? entry.actual_end_at,
                    )
                  }}
                  to {{ formatSittingDateTime(entry.actual_start_at) }} –
                  {{ formatSittingDateTime(entry.actual_end_at) }}. Reason:
                  {{ entry.raiser_adjustment_reason }}
                </v-alert>
                <dl v-if="entry.feedback_status !== 'draft'" class="answer-list">
                  <div>
                    <dt>Adjustment in the first few hours and over time</dt>
                    <dd>{{ entry.adjustment_notes }}</dd>
                  </div>
                  <div>
                    <dt>Children and other pets</dt>
                    <dd>{{ entry.children_pets_notes }}</dd>
                  </div>
                  <div>
                    <dt>Grooming</dt>
                    <dd>{{ entry.grooming_notes }}</dd>
                  </div>
                  <div>
                    <dt>Greetings with people and other dogs</dt>
                    <dd>{{ entry.greeting_notes }}</dd>
                  </div>
                  <div>
                    <dt>Confidence in public</dt>
                    <dd>{{ entry.public_confidence_notes }}</dd>
                  </div>
                  <div>
                    <dt>Doorway behavior</dt>
                    <dd>{{ formatDoorwayBehavior(entry.doorway_behavior) }}</dd>
                  </div>
                  <div>
                    <dt>Beds and furniture</dt>
                    <dd>{{ entry.furniture_notes }}</dd>
                  </div>
                  <div>
                    <dt>Bathroom trips and accidents</dt>
                    <dd>{{ entry.bathroom_notes }}</dd>
                  </div>
                  <div>
                    <dt>Biggest issue</dt>
                    <dd>{{ entry.biggest_issue }}</dd>
                  </div>
                  <div>
                    <dt>Overall behavior at home and in public</dt>
                    <dd>{{ entry.overall_behavior }}</dd>
                  </div>
                  <div>
                    <dt>Additional comments</dt>
                    <dd>{{ entry.additional_comments }}</dd>
                  </div>
                </dl>
              </v-expansion-panel-text>
            </v-expansion-panel>
          </v-expansion-panels>
        </section>
      </template>
    </v-container>

    <v-dialog v-model="editDialog" max-width="720" scrollable>
      <v-card class="edit-card">
        <v-card-title>
          {{
            currentCard ? `Edit ${currentDog?.name}’s card` : `Create ${currentDog?.name}’s card`
          }}
        </v-card-title>
        <v-card-text>
          <v-text-field
            v-model="cardForm.raisers_name"
            label="Raiser name(s)"
            maxlength="120"
            required
            variant="outlined"
          />
          <v-select
            v-if="isMaster"
            v-model="cardRaiserUserIds"
            label="Assigned Raiser accounts"
            :items="
              raisers.map((raiser) => ({
                title: raiser.display_name || raiser.email,
                value: raiser.user_id,
              }))
            "
            hint="Optional. Assigned Raisers can manage this dog's access and edit its card."
            persistent-hint
            multiple
            chips
            closable-chips
            clearable
            variant="outlined"
            @update:model-value="syncCardRaiserNames"
          />
          <v-text-field
            v-model="cardForm.date_label"
            label="Status or date"
            maxlength="120"
            variant="outlined"
          />
          <v-textarea
            v-model="cardForm.bio"
            label="Biography"
            :maxlength="MAX_RAISER_BIO_LENGTH"
            rows="4"
            :counter="MAX_RAISER_BIO_LENGTH"
            hint="Longer bios scroll within the public card."
            variant="outlined"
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
          <v-file-input
            v-if="isMaster || authRole === 'raiser'"
            label="Photo (JPEG, PNG, WebP; up to 10 MB)"
            accept="image/jpeg,image/png,image/webp"
            prepend-icon=""
            prepend-inner-icon="mdi-image-plus"
            variant="outlined"
            @update:model-value="handlePhotoChange"
          />
          <p v-if="isMaster || authRole === 'raiser'" class="photo-hint">
            {{
              photoFile
                ? 'A new photo is selected and will replace the current one when saved.'
                : currentCard
                  ? 'The current photo stays in place unless you upload a replacement.'
                  : 'Choose a photo to add to this card.'
            }}
          </p>
          <v-checkbox
            v-if="isMaster"
            v-model="cardForm.published"
            label="Show this card publicly"
            hide-details
            color="primary"
          />
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="editDialog = false">Cancel</v-btn>
          <v-btn color="primary" rounded="pill" :loading="saving" @click="saveCard">
            Save card
          </v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>

    <v-dialog v-model="feedbackReviewDialog" max-width="560">
      <v-card class="edit-card">
        <v-card-title>
          {{
            feedbackReviewAction === 'approve'
              ? 'Review sitter feedback'
              : 'Edit approved sitting time'
          }}
        </v-card-title>
        <v-card-text>
          <p class="dialog-description">
            Sitter responses are locked. You may adjust only the actual start and end times.
            Volunteer hours are recalculated automatically.
          </p>
          <div class="time-fields">
            <QuarterHourDateTimeField
              v-model="feedbackReviewForm.startsAt"
              label="Actual start"
            />
            <QuarterHourDateTimeField
              v-model="feedbackReviewForm.endsAt"
              label="Actual end"
            />
          </div>
          <v-textarea
            v-if="
              feedbackReviewAction === 'approve' &&
              authRole === 'raiser' &&
              feedbackReviewTimesChanged
            "
            v-model="feedbackReviewForm.adjustmentReason"
            label="Why are you adjusting the sitting time?"
            maxlength="1000"
            required
            rows="3"
            variant="outlined"
          />
          <p v-if="feedbackReviewAction === 'approve' && authRole === 'raiser'">
            If you change either time, explain why before approving. The sitter will see the
            original time, approved time, and reason in their History.
          </p>
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="feedbackReviewDialog = false">Cancel</v-btn>
          <v-btn color="primary" rounded="pill" :loading="saving" @click="saveFeedbackReview">
            {{ feedbackReviewAction === 'approve' ? 'Approve feedback' : 'Save date and time' }}
          </v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>
  </main>
</template>

<style scoped>
.dog-feedback-page {
  min-height: 75vh;
  padding: 48px 0 80px;
  background: var(--color-background);
}

.dog-feedback-container {
  max-width: 1080px !important;
}

.page-header,
.profile-title,
.section-title {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 20px;
}

.page-header {
  margin-bottom: 28px;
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

.page-header > div > p:last-child,
.profile-copy > p,
.dog-card p,
.muted-copy {
  margin-top: 8px;
  color: var(--color-muted);
  line-height: 1.65;
}

.dog-grid {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: 16px;
}

.dog-sections {
  display: grid;
  gap: 28px;
}

.dog-directory-section {
  display: grid;
  gap: 12px;
}

.dog-section-heading {
  display: flex;
  align-items: baseline;
  justify-content: space-between;
  gap: 16px;
}

.dog-section-heading h2 {
  color: var(--color-heading);
  font-size: clamp(1.2rem, 2.5vw, 1.5rem);
  font-weight: 750;
}

.dog-section-heading span {
  color: var(--color-muted);
  font-size: 0.86rem;
}

.dog-section-empty {
  padding: 20px;
  border: 1px dashed var(--color-border);
  border-radius: 14px;
  background: rgba(255, 255, 255, 0.6);
}

.dog-card,
.profile-card,
.edit-card {
  display: flex;
  max-height: min(90vh, 900px);
  flex-direction: column;
  overflow: hidden;
  border: 1px solid var(--color-border);
  border-radius: 18px;
  background: #fff;
  box-shadow: var(--color-shadow);
}

.dog-card {
  display: flex;
  align-items: center;
  justify-content: space-between;
  padding: 22px;
  color: inherit;
  text-decoration: none;
}

.dog-card h2,
.profile-copy h2,
.section-title h2 {
  font-size: 1.45rem;
}

.profile-copy {
  padding: 22px 26px 26px;
}

.profile-copy > p {
  white-space: pre-line;
}

.feedback-section {
  margin-top: 32px;
}

.feedback-admin-actions {
  display: flex;
  justify-content: flex-end;
  margin-bottom: 16px;
}

.section-title {
  margin-bottom: 16px;
}

.feedback-heading {
  display: grid;
  gap: 4px;
}

.feedback-heading strong {
  color: var(--color-heading);
}

.feedback-heading span {
  color: var(--color-muted);
  font-size: 0.88rem;
}

.answer-list {
  display: grid;
  gap: 16px;
  margin: 0;
}

.answer-list > div {
  display: grid;
  gap: 5px;
}

.answer-list dt {
  color: var(--color-heading);
  font-weight: 700;
}

.answer-list dd {
  margin: 0;
  color: var(--color-text);
  line-height: 1.65;
  white-space: pre-line;
}

.edit-card :deep(.v-card-text) {
  min-height: 0;
  overflow-y: auto;
}

.photo-hint {
  margin: -8px 0 16px;
  color: var(--color-muted);
  font-size: 0.9rem;
  line-height: 1.5;
}

.empty-state {
  padding: 28px 16px;
  color: var(--color-muted);
  text-align: center;
}

@media (max-width: 650px) {
  .page-header,
  .profile-title {
    align-items: flex-start;
    flex-direction: column;
  }

  .dog-grid {
    grid-template-columns: 1fr;
  }
}
</style>
