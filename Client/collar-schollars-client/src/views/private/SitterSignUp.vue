<script setup lang="ts">
import { computed, onMounted, onUnmounted, reactive, ref, watch } from 'vue'
import { useRouter } from 'vue-router'
import { authProfile, authUser } from '@/lib/auth'
import {
  fromLocalDateTime,
  getCentralDateKey,
  hasQuarterHourPrecision,
  toLocalDateTime,
} from '@/lib/centralTime'
import QuarterHourDateTimeField from '@/components/common/QuarterHourDateTimeField.vue'
import type {
  AvailabilityBlock,
  Dog,
  OpenInterval,
  RequestWithDetails,
  SitterFeedback,
} from '@/types/app'
import type { ReservedInterval } from '@/types/app'
import { listDogsForSitting } from '@/services/dogs'
import {
  downloadDogSitterSheet,
  listDogSitterSheetIds,
  uploadDogSitterSheet,
} from '@/services/sitterSheets'
import {
  cancelSittingRequest,
  createAvailabilityBlock,
  createRecurringAvailabilityBlocks,
  createSittingRequest,
  decideSittingRequest,
  deleteAvailabilityBlock,
  getOpenIntervals,
  listAvailabilityBlocks,
  listReservedIntervals,
  listSittingRequests,
  markSittingRequestNotHeld,
  removeAcceptedSitting,
  updateAvailabilityBlock,
} from '@/services/scheduling'
import {
  discardSitterFeedbackDraft,
  listSitterFeedback,
  saveSitterFeedbackDraft,
  submitSitterFeedbackDraft,
} from '@/services/sitterFeedback'

type SheetTab = 'available' | 'my-requests' | 'history' | 'received'
type RaiserAvailabilityView = 'finder' | 'manage'

const router = useRouter()
const blocks = ref<AvailabilityBlock[]>([])
const requests = ref<RequestWithDetails[]>([])
const reservations = ref<ReservedInterval[]>([])
const dogs = ref<Dog[]>([])
const feedbackRecords = ref<SitterFeedback[]>([])
const tab = ref<SheetTab>('available')
const raiserAvailabilityView = ref<RaiserAvailabilityView>('finder')
const availabilityDogFilter = ref('all')
const availabilityDateFilter = ref('all')
const loading = ref(true)
const saving = ref(false)
const errorMessage = ref('')
const noticeMessage = ref('')
const availabilityDialog = ref(false)
const requestDialog = ref(false)
const feedbackDialog = ref(false)
const editingBlockId = ref<string | null>(null)
const selectedInterval = ref<OpenInterval | null>(null)
const selectedFeedbackRequest = ref<RequestWithDetails | null>(null)
const selectedHistoryFeedback = ref<SitterFeedback | null>(null)
const historyAdjustmentDialog = ref(false)
const autoOpenedFeedbackRequestIds = new Set<string>()
const currentTime = ref(Date.now())
let clockInterval: ReturnType<typeof setInterval> | undefined
const sitterSheetDogIds = ref(new Set<string>())
const sitterSheetFiles = reactive<Record<string, File | null>>({})
const uploadingSitterSheetDogId = ref<string | null>(null)
const downloadingSitterSheetDogId = ref<string | null>(null)
const viewingSitterSheetDogId = ref<string | null>(null)
const sitterSheetDialog = ref(false)
const sitterSheetObjectUrl = ref('')
const viewingSitterSheetName = ref('')
const sitterSheetError = ref('')
const sitterSheetNotice = ref('')

const availabilityForm = reactive({
  dogId: '',
  startsAt: '',
  endsAt: '',
  highPriority: false,
  repeatWeekly: false,
  repeatUntil: '',
})
const requestForm = reactive({ startsAt: '', endsAt: '' })
const feedbackForm = reactive({
  feedbackId: null as string | null,
  dogId: '',
  sitterName: authProfile.value?.display_name || '',
  actualStartsAt: '',
  actualEndsAt: '',
  originalActualStartAt: null as string | null,
  originalActualEndAt: null as string | null,
  adjustmentNotes: '',
  childrenPetsNotes: '',
  groomingNotes: '',
  greetingNotes: '',
  publicConfidenceNotes: '',
  doorwayWaited: '',
  doorwayBolted: '',
  furnitureNotes: '',
  bathroomNotes: '',
  biggestIssue: '',
  overallBehavior: '',
  additionalComments: '',
})

const feedbackHours = computed<number | null>(() => {
  if (!feedbackForm.actualStartsAt || !feedbackForm.actualEndsAt) return null
  try {
    const { actualStartAt, actualEndAt } = getFeedbackTimeInput(false)
    const start = new Date(actualStartAt).getTime()
    const end = new Date(actualEndAt).getTime()
    if (!Number.isFinite(start) || !Number.isFinite(end) || end <= start) return null
    return Number(((end - start) / 3_600_000).toFixed(2))
  } catch (error) {
    if (error instanceof Error) return null
    throw error
  }
})
const feedbackEndTime = computed<number | null>(() => {
  if (!feedbackForm.actualEndsAt) return null
  try {
    return new Date(getFeedbackTimeInput(false).actualEndAt).getTime()
  } catch (error) {
    if (error instanceof Error) return null
    throw error
  }
})
const feedbackCanSubmit = computed(
  () =>
    feedbackHours.value !== null &&
    feedbackEndTime.value !== null &&
    feedbackEndTime.value <= currentTime.value,
)

const role = computed(() => authProfile.value?.role ?? null)
const isRaiser = computed(() => role.value === 'raiser')
const isMaster = computed(() => role.value === 'master')
const isSitter = computed(() => role.value === 'sitter')
const canManage = computed(() => isRaiser.value || isMaster.value)
const myDogIds = computed(() => new Set(dogs.value.map((dog) => dog.id)))
const openIntervals = computed(() => getOpenIntervals(blocks.value, reservations.value))
const blocksWithAvailability = computed(() =>
  blocks.value
    .map((block) => ({
      block,
      intervals: openIntervals.value.filter((interval) => interval.block.id === block.id),
      activeRequests: requests.value.filter(
        (request) =>
          request.block_id === block.id &&
          (request.status === 'pending' ||
            (request.status === 'accepted' && !request.completed_at)),
      ),
    }))
    .filter((entry) => entry.intervals.length > 0 || canManage.value),
)
const sitterSlots = computed(() =>
  blocksWithAvailability.value
    .flatMap((entry) =>
      entry.intervals.map((interval) => ({
        block: entry.block,
        interval,
      })),
    )
    .sort(
      (a, b) =>
        a.interval.startsAt.localeCompare(b.interval.startsAt) ||
        a.interval.endsAt.localeCompare(b.interval.endsAt) ||
        a.block.dog_name.localeCompare(b.block.dog_name),
    ),
)
const sitterDogOptions = computed(() => {
  const dogNames = new Map<string, string>()
  for (const slot of sitterSlots.value) {
    dogNames.set(slot.block.dog_id, slot.block.dog_name)
  }
  return [
    { title: 'All dogs', value: 'all' },
    ...[...dogNames.entries()]
      .sort((a, b) => a[1].localeCompare(b[1]))
      .map(([value, title]) => ({ title, value })),
  ]
})
const sitterDateOptions = computed(() => {
  const dates = [...new Set(sitterSlots.value.map((slot) => getCentralDateKey(slot.interval.startsAt)))]
  return [
    { title: 'All upcoming dates', value: 'all' },
    ...dates.map((value) => ({
      title: formatDate(`${value}T12:00:00.000Z`),
      value,
    })),
  ]
})
const filteredSitterSlots = computed(() =>
  sitterSlots.value.filter(
    (slot) =>
      (availabilityDogFilter.value === 'all' ||
        slot.block.dog_id === availabilityDogFilter.value) &&
      (availabilityDateFilter.value === 'all' ||
        getCentralDateKey(slot.interval.startsAt) === availabilityDateFilter.value),
  ),
)
const groupedSitterSlots = computed(() => {
  const groups = new Map<
    string,
    { dateKey: string; slots: (typeof filteredSitterSlots.value)[number][] }
  >()
  for (const slot of filteredSitterSlots.value) {
    const dateKey = getCentralDateKey(slot.interval.startsAt)
    const group = groups.get(dateKey) ?? { dateKey, slots: [] }
    group.slots.push(slot)
    groups.set(dateKey, group)
  }
  return [...groups.values()]
})
const myRequests = computed(() =>
  requests.value.filter((request) => request.sitter_user_id === authUser.value?.id),
)
const myFeedbackHistory = computed(() =>
  feedbackRecords.value
    .filter((entry) => entry.sitter_user_id === authUser.value?.id)
    .sort(
      (a, b) =>
        b.actual_start_at.localeCompare(a.actual_start_at) ||
        b.created_at.localeCompare(a.created_at),
    ),
)
const receivedRequests = computed(() =>
  requests.value
    .filter(
      (request) => isMaster.value || request.raiser_user_ids.includes(authUser.value?.id ?? ''),
    )
    .sort(
      (left, right) =>
        Number(canMarkSittingNotHeld(right)) - Number(canMarkSittingNotHeld(left)) ||
        right.request_start_at.localeCompare(left.request_start_at),
    ),
)
const unplannedFeedbackFollowups = computed(() =>
  feedbackRecords.value.filter(
    (entry) => !entry.request_id && entry.feedback_status !== 'approved',
  ),
)
const pendingReceivedCount = computed(
  () =>
    receivedRequests.value.filter(
      (request) => request.status === 'pending' || canMarkSittingNotHeld(request),
    ).length,
)

function formatTime(dateTime: string) {
  return new Intl.DateTimeFormat('en-US', {
    hour: 'numeric',
    minute: '2-digit',
    timeZone: 'America/Chicago',
  }).format(new Date(dateTime))
}

function formatDate(dateTime: string) {
  return new Intl.DateTimeFormat('en-US', {
    weekday: 'long',
    month: 'long',
    day: 'numeric',
    year: 'numeric',
    timeZone: 'America/Chicago',
  }).format(new Date(dateTime))
}

function formatOpenDuration(startsAt: string, endsAt: string) {
  const minutes = Math.round(
    (new Date(endsAt).getTime() - new Date(startsAt).getTime()) / 60_000,
  )
  const hours = Math.floor(minutes / 60)
  const remainingMinutes = minutes % 60
  if (!hours) return `${minutes} min open`
  if (!remainingMinutes) return `${hours} hr${hours === 1 ? '' : 's'} open`
  return `${hours} hr${hours === 1 ? '' : 's'} ${remainingMinutes} min open`
}

function clearAvailabilityFilters() {
  availabilityDogFilter.value = 'all'
  availabilityDateFilter.value = 'all'
}

function formatDateTime(dateTime: string) {
  return `${formatDate(dateTime)} · ${formatTime(dateTime)}`
}

function feedbackForRequest(requestId: string) {
  return feedbackRecords.value.find((entry) => entry.request_id === requestId) ?? null
}

function feedbackStatusLabel(entry: SitterFeedback | null) {
  if (!entry) return 'Awaiting sitter form'
  if (entry.feedback_status === 'draft') return 'Draft in progress'
  if (entry.feedback_status === 'submitted') return 'Awaiting approval'
  return 'Approved'
}

function canContinueFeedback(entry: SitterFeedback) {
  if (!entry.request_id) return dogs.value.some((dog) => dog.id === entry.dog_id)
  const request = myRequests.value.find((candidate) => candidate.id === entry.request_id)
  return request?.status === 'accepted' && !request.completed_at
}

function formatRequestRange(startAt: string, endAt: string) {
  const end = formatDate(startAt) === formatDate(endAt) ? formatTime(endAt) : formatDateTime(endAt)
  return `${formatDateTime(startAt)}–${end}`
}

function phoneHref(phone: string) {
  return `tel:${phone.replace(/[^\d+]/g, '')}`
}

function validateTimeRange(startsAt: string, endsAt: string) {
  const start = new Date(fromLocalDateTime(startsAt)).getTime()
  const end = new Date(fromLocalDateTime(endsAt)).getTime()
  if (!Number.isFinite(start) || !Number.isFinite(end) || end <= start) {
    throw new Error('The end time must be after the start time.')
  }
  if (start <= Date.now()) throw new Error('Choose a start time in the future.')
  if (!hasQuarterHourPrecision(startsAt) || !hasQuarterHourPrecision(endsAt)) {
    throw new Error('Choose times in 15-minute increments.')
  }
  if (end - start < 30 * 60_000) {
    throw new Error('A sitting interval must be at least 30 minutes.')
  }
}

async function refreshData() {
  loading.value = true
  errorMessage.value = ''
  try {
    const [nextBlocks, nextRequests, nextReservations, nextDogs, nextFeedback] =
      await Promise.all([
        listAvailabilityBlocks(),
        listSittingRequests(),
        listReservedIntervals(),
        role.value && authUser.value
          ? listDogsForSitting(role.value, authUser.value.id)
          : Promise.resolve([]),
        authUser.value ? listSitterFeedback() : Promise.resolve([]),
      ])
    blocks.value = nextBlocks
    requests.value = nextRequests
    reservations.value = nextReservations
    dogs.value = nextDogs
    feedbackRecords.value = nextFeedback
    sitterSheetError.value = ''
    sitterSheetDogIds.value = new Set()
    const sheetDogIds = new Set(nextDogs.map((dog) => dog.id))
    const currentUserId = authUser.value?.id
    for (const request of nextRequests) {
      if (
        request.status === 'accepted' &&
        (request.sitter_user_id === currentUserId ||
          request.raiser_user_ids.includes(currentUserId ?? ''))
      ) {
        sheetDogIds.add(request.dog_id)
      }
    }
    if (sheetDogIds.size) {
      try {
        sitterSheetDogIds.value = await listDogSitterSheetIds([...sheetDogIds])
      } catch (error) {
        const message =
          error instanceof Error ? error.message : 'Could not load sitter sheet files.'
        sitterSheetError.value = message
        if (isSitter.value) errorMessage.value = message
      }
    }
  } catch (error) {
    errorMessage.value =
      error instanceof Error ? error.message : 'Could not load the sitting schedule.'
  } finally {
    loading.value = false
  }
}

async function uploadSitterSheet(dog: Dog) {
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

async function downloadSitterSheet(dog: Dog) {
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

async function downloadRequestSitterSheet(request: RequestWithDetails) {
  errorMessage.value = ''
  downloadingSitterSheetDogId.value = request.dog_id
  try {
    const file = await downloadDogSitterSheet(request.dog_id)
    const url = URL.createObjectURL(file)
    const link = document.createElement('a')
    link.href = url
    link.download = `${request.dog_name} sitter sheet.pdf`
    document.body.append(link)
    link.click()
    link.remove()
    window.setTimeout(() => URL.revokeObjectURL(url), 1000)
  } catch (error) {
    errorMessage.value =
      error instanceof Error
        ? error.message
        : `Could not download ${request.dog_name}'s sitter sheet.`
  } finally {
    downloadingSitterSheetDogId.value = null
  }
}

function releaseSitterSheetPreview() {
  if (!sitterSheetObjectUrl.value) return
  URL.revokeObjectURL(sitterSheetObjectUrl.value)
  sitterSheetObjectUrl.value = ''
}

watch(sitterSheetDialog, (open) => {
  if (!open) {
    releaseSitterSheetPreview()
    viewingSitterSheetName.value = ''
  }
})

async function viewRequestSitterSheet(request: RequestWithDetails) {
  errorMessage.value = ''
  viewingSitterSheetDogId.value = request.dog_id
  try {
    const file = await downloadDogSitterSheet(request.dog_id)
    releaseSitterSheetPreview()
    sitterSheetObjectUrl.value = URL.createObjectURL(file)
    viewingSitterSheetName.value = request.dog_name
    sitterSheetDialog.value = true
  } catch (error) {
    errorMessage.value =
      error instanceof Error ? error.message : `Could not open ${request.dog_name}'s sitter sheet.`
  } finally {
    viewingSitterSheetDogId.value = null
  }
}

function resetAvailabilityForm() {
  Object.assign(availabilityForm, {
    dogId: dogs.value[0]?.id ?? '',
    startsAt: '',
    endsAt: '',
    highPriority: false,
    repeatWeekly: false,
    repeatUntil: '',
  })
  editingBlockId.value = null
}

function openCreateAvailability() {
  resetAvailabilityForm()
  availabilityDialog.value = true
}

function openEditAvailability(block: AvailabilityBlock) {
  editingBlockId.value = block.id
  Object.assign(availabilityForm, {
    dogId: block.dog_id,
    startsAt: toLocalDateTime(block.starts_at),
    endsAt: toLocalDateTime(block.ends_at),
    highPriority: block.high_priority,
  })
  availabilityDialog.value = true
}

function openRequestDialog(interval: OpenInterval) {
  selectedInterval.value = interval
  requestForm.startsAt = toLocalDateTime(interval.startsAt)
  requestForm.endsAt = toLocalDateTime(interval.endsAt)
  errorMessage.value = ''
  requestDialog.value = true
}

function buildWeeklyOccurrences() {
  const firstDate = availabilityForm.startsAt.slice(0, 10)
  const endDate = availabilityForm.endsAt.slice(0, 10)
  if (!firstDate || !endDate || firstDate !== endDate) {
    throw new Error('For a weekly schedule, choose the same date for Start and End.')
  }
  if (!availabilityForm.repeatUntil || availabilityForm.repeatUntil < firstDate) {
    throw new Error('Choose a repeat-through date on or after the first sitting date.')
  }
  if (!/^\d{4}-\d{2}-\d{2}$/.test(availabilityForm.repeatUntil)) {
    throw new Error('Choose a valid repeat-through date.')
  }

  const dates: string[] = []
  const currentDate = new Date(`${firstDate}T00:00:00Z`)
  const finalDate = new Date(`${availabilityForm.repeatUntil}T00:00:00Z`)
  if (
    !Number.isFinite(currentDate.getTime()) ||
    !Number.isFinite(finalDate.getTime()) ||
    finalDate.toISOString().slice(0, 10) !== availabilityForm.repeatUntil
  ) {
    throw new Error('Choose a valid repeat-through date.')
  }
  while (currentDate <= finalDate) {
    if (dates.length === 104) {
      throw new Error('A weekly schedule can include at most 104 occurrences (two years).')
    }
    dates.push(currentDate.toISOString().slice(0, 10))
    currentDate.setUTCDate(currentDate.getUTCDate() + 7)
  }

  return dates.map((date) => {
    const startsAt = `${date}T${availabilityForm.startsAt.slice(11, 16)}`
    const endsAt = `${date}T${availabilityForm.endsAt.slice(11, 16)}`
    validateTimeRange(startsAt, endsAt)
    return {
      startsAt: fromLocalDateTime(startsAt),
      endsAt: fromLocalDateTime(endsAt),
    }
  })
}

async function saveAvailability() {
  errorMessage.value = ''
  noticeMessage.value = ''
  saving.value = true
  try {
    validateTimeRange(availabilityForm.startsAt, availabilityForm.endsAt)
    const input = {
      dogId: availabilityForm.dogId,
      startsAt: fromLocalDateTime(availabilityForm.startsAt),
      endsAt: fromLocalDateTime(availabilityForm.endsAt),
      highPriority: availabilityForm.highPriority,
    }
    if (!input.dogId) throw new Error('Select a dog assigned to you.')

    if (editingBlockId.value) {
      await updateAvailabilityBlock(editingBlockId.value, input)
      noticeMessage.value = 'Availability updated.'
    } else if (availabilityForm.repeatWeekly) {
      const occurrences = buildWeeklyOccurrences()
      await createRecurringAvailabilityBlocks({
        ...input,
        occurrences,
      })
      noticeMessage.value = `Created ${occurrences.length} weekly availability slots.`
    } else {
      await createAvailabilityBlock(input)
      noticeMessage.value = 'Availability posted.'
    }

    availabilityDialog.value = false
    resetAvailabilityForm()
    await refreshData()
  } catch (error) {
    errorMessage.value =
      error instanceof Error ? error.message : 'Could not save this availability.'
  } finally {
    saving.value = false
  }
}

async function removeAvailability(block: AvailabilityBlock) {
  if (
    !window.confirm(`Remove ${block.dog_name}'s availability on ${formatDate(block.starts_at)}?`)
  ) {
    return
  }
  errorMessage.value = ''
  noticeMessage.value = ''
  try {
    await deleteAvailabilityBlock(block.id)
    noticeMessage.value = 'Availability removed.'
    await refreshData()
  } catch (error) {
    errorMessage.value =
      error instanceof Error ? error.message : 'Could not remove this availability.'
  }
}

async function submitRequest() {
  if (!selectedInterval.value) return
  errorMessage.value = ''
  noticeMessage.value = ''
  saving.value = true
  try {
    validateTimeRange(requestForm.startsAt, requestForm.endsAt)
    const startsAt = fromLocalDateTime(requestForm.startsAt)
    const endsAt = fromLocalDateTime(requestForm.endsAt)
    if (
      new Date(startsAt) < new Date(selectedInterval.value.startsAt) ||
      new Date(endsAt) > new Date(selectedInterval.value.endsAt)
    ) {
      throw new Error('Choose a time within the currently available interval.')
    }

    await createSittingRequest({
      blockId: selectedInterval.value.block.id,
      startsAt,
      endsAt,
    })
    requestDialog.value = false
    noticeMessage.value = 'Your request is pending. The Raiser will review it.'
    await refreshData()
  } catch (error) {
    errorMessage.value =
      error instanceof Error ? error.message : 'Could not submit your sitting request.'
  } finally {
    saving.value = false
  }
}

async function handleDecision(request: RequestWithDetails, decision: 'accepted' | 'declined') {
  errorMessage.value = ''
  noticeMessage.value = ''
  saving.value = true
  try {
    await decideSittingRequest(request.id, decision)
    noticeMessage.value =
      decision === 'accepted'
        ? 'Request accepted. Remaining portions are available to other sitters.'
        : 'Request declined. That time is available again.'
    await refreshData()
  } catch (error) {
    errorMessage.value = error instanceof Error ? error.message : 'Could not decide this request.'
  } finally {
    saving.value = false
  }
}

async function cancelRequest(request: RequestWithDetails, asManager = false) {
  const isAcceptedRemoval = asManager && request.status === 'accepted'
  const prompt = isAcceptedRemoval
    ? `Remove this accepted sitting for ${request.dog_name}? The completed record and any feedback will remain in the history.`
    : `Cancel this sitting request for ${request.dog_name}? The time will become available again.`
  if (!window.confirm(prompt)) {
    return
  }
  errorMessage.value = ''
  noticeMessage.value = ''
  saving.value = true
  try {
    if (isAcceptedRemoval) {
      await removeAcceptedSitting(request.id)
    } else {
      await cancelSittingRequest(request.id)
    }
    noticeMessage.value = isAcceptedRemoval
      ? 'Sitting removed. Its record remains in history.'
      : 'Sitting request canceled. The time is available again.'
    await refreshData()
  } catch (error) {
    errorMessage.value = error instanceof Error ? error.message : 'Could not cancel this request.'
  } finally {
    saving.value = false
  }
}

async function markSittingNotHeld(request: RequestWithDetails) {
  if (
    !window.confirm(
      `Mark ${request.dog_name}'s sitting as not held? Only do this if the sitting did not take place. This closes the request and keeps it in history.`,
    )
  ) {
    return
  }
  errorMessage.value = ''
  noticeMessage.value = ''
  saving.value = true
  try {
    await markSittingRequestNotHeld(request.id)
    await refreshData()
    noticeMessage.value = 'Sitting marked as not held. Its record remains in history.'
  } catch (error) {
    errorMessage.value =
      error instanceof Error ? error.message : 'Could not close this sitting as not held.'
  } finally {
    saving.value = false
  }
}

function canOpenFeedback(request: RequestWithDetails) {
  const feedback = feedbackForRequest(request.id)
  return (
    isSitter.value &&
    request.sitter_user_id === authUser.value?.id &&
    request.status === 'accepted' &&
    !request.completed_at &&
    new Date(request.request_start_at).getTime() <= currentTime.value &&
    (!feedback || feedback.feedback_status === 'draft')
  )
}

function openFeedbackDialog(request: RequestWithDetails) {
  autoOpenedFeedbackRequestIds.add(request.id)
  selectedFeedbackRequest.value = request
  const existing = feedbackForRequest(request.id)
  const startAt =
    existing?.actual_start_at ?? request.actual_start_at ?? request.request_start_at
  const endAt = existing?.actual_end_at ?? request.actual_end_at ?? request.request_end_at
  Object.assign(feedbackForm, {
    feedbackId: existing?.feedback_status === 'draft' ? existing.id : null,
    dogId: request.dog_id,
    sitterName:
      existing?.sitter_name || authProfile.value?.display_name || authProfile.value?.email || '',
    actualStartsAt: toLocalDateTime(startAt),
    actualEndsAt: toLocalDateTime(endAt),
    originalActualStartAt: startAt,
    originalActualEndAt: endAt,
    adjustmentNotes: existing?.adjustment_notes ?? '',
    childrenPetsNotes: existing?.children_pets_notes ?? '',
    groomingNotes: existing?.grooming_notes ?? '',
    greetingNotes: existing?.greeting_notes ?? '',
    publicConfidenceNotes: existing?.public_confidence_notes ?? '',
    doorwayWaited:
      existing?.doorway_behavior?.find((answer) => answer === 'Yes' || answer === 'No') ?? '',
    doorwayBolted:
      existing?.doorway_behavior?.find(
        (answer) =>
          answer === 'Yes, they bolted through' || answer === 'No, they did not bolt through',
      ) ?? '',
    furnitureNotes: existing?.furniture_notes ?? '',
    bathroomNotes: existing?.bathroom_notes ?? '',
    biggestIssue: existing?.biggest_issue ?? '',
    overallBehavior: existing?.overall_behavior ?? '',
    additionalComments: existing?.additional_comments ?? '',
  })
  errorMessage.value = ''
  noticeMessage.value = ''
  feedbackDialog.value = true
}

function openUnscheduledFeedbackDialog(existing?: SitterFeedback) {
  selectedFeedbackRequest.value = null
  selectedHistoryFeedback.value = null
  const roundedNow = Math.floor(currentTime.value / 900_000) * 900_000
  Object.assign(feedbackForm, {
    feedbackId: existing?.id ?? null,
    dogId: existing?.dog_id ?? dogs.value[0]?.id ?? '',
    sitterName:
      existing?.sitter_name || authProfile.value?.display_name || authProfile.value?.email || '',
    actualStartsAt: toLocalDateTime(
      existing?.actual_start_at ?? new Date(roundedNow).toISOString(),
    ),
    actualEndsAt: toLocalDateTime(
      existing?.actual_end_at ?? new Date(roundedNow + 3_600_000).toISOString(),
    ),
    originalActualStartAt: existing?.actual_start_at ?? new Date(roundedNow).toISOString(),
    originalActualEndAt: existing?.actual_end_at ?? new Date(roundedNow + 3_600_000).toISOString(),
    adjustmentNotes: existing?.adjustment_notes ?? '',
    childrenPetsNotes: existing?.children_pets_notes ?? '',
    groomingNotes: existing?.grooming_notes ?? '',
    greetingNotes: existing?.greeting_notes ?? '',
    publicConfidenceNotes: existing?.public_confidence_notes ?? '',
    doorwayWaited:
      existing?.doorway_behavior?.find((answer) => answer === 'Yes' || answer === 'No') ?? '',
    doorwayBolted:
      existing?.doorway_behavior?.find(
        (answer) =>
          answer === 'Yes, they bolted through' || answer === 'No, they did not bolt through',
      ) ?? '',
    furnitureNotes: existing?.furniture_notes ?? '',
    bathroomNotes: existing?.bathroom_notes ?? '',
    biggestIssue: existing?.biggest_issue ?? '',
    overallBehavior: existing?.overall_behavior ?? '',
    additionalComments: existing?.additional_comments ?? '',
  })
  errorMessage.value = ''
  noticeMessage.value = ''
  feedbackDialog.value = true
}

function getFeedbackTimeInput(requireEnded: boolean) {
  const actualStartAt =
    feedbackForm.originalActualStartAt &&
    feedbackForm.actualStartsAt === toLocalDateTime(feedbackForm.originalActualStartAt)
      ? feedbackForm.originalActualStartAt
      : fromLocalDateTime(feedbackForm.actualStartsAt)
  const actualEndAt =
    feedbackForm.originalActualEndAt &&
    feedbackForm.actualEndsAt === toLocalDateTime(feedbackForm.originalActualEndAt)
      ? feedbackForm.originalActualEndAt
      : fromLocalDateTime(feedbackForm.actualEndsAt)
  const actualStart = new Date(actualStartAt).getTime()
  const actualEnd = new Date(actualEndAt).getTime()
  if (actualStart >= actualEnd || actualStart > currentTime.value) {
    throw new Error('Enter an actual start before the end time; the start cannot be in the future.')
  }
  if (
    !hasQuarterHourPrecision(feedbackForm.actualStartsAt) ||
    !hasQuarterHourPrecision(feedbackForm.actualEndsAt)
  ) {
    throw new Error('Choose actual times in 15-minute increments.')
  }
  if ((actualEnd - actualStart) / 3_600_000 > 504) {
    throw new Error('The sitting duration must be no more than 504 hours.')
  }
  if (requireEnded && actualEnd > currentTime.value) {
    throw new Error('You can submit the form after the actual sitting end time.')
  }
  return { actualStartAt, actualEndAt }
}

async function persistFeedbackDraft() {
  if (!feedbackForm.sitterName.trim()) {
    throw new Error('Enter your name before saving the feedback draft.')
  }
  if (!feedbackForm.dogId) throw new Error('Choose a dog for this feedback form.')
  const { actualStartAt, actualEndAt } = getFeedbackTimeInput(false)
  const feedbackId = await saveSitterFeedbackDraft({
    feedbackId: feedbackForm.feedbackId,
    requestId: selectedFeedbackRequest.value?.id ?? null,
    dogId: feedbackForm.dogId,
    sitterName: feedbackForm.sitterName,
    actualStartAt,
    actualEndAt,
    adjustmentNotes: feedbackForm.adjustmentNotes,
    childrenPetsNotes: feedbackForm.childrenPetsNotes,
    groomingNotes: feedbackForm.groomingNotes,
    greetingNotes: feedbackForm.greetingNotes,
    publicConfidenceNotes: feedbackForm.publicConfidenceNotes,
    doorwayBehavior: [feedbackForm.doorwayWaited, feedbackForm.doorwayBolted].filter(Boolean),
    furnitureNotes: feedbackForm.furnitureNotes,
    bathroomNotes: feedbackForm.bathroomNotes,
    biggestIssue: feedbackForm.biggestIssue,
    overallBehavior: feedbackForm.overallBehavior,
    additionalComments: feedbackForm.additionalComments,
  })
  feedbackForm.feedbackId = feedbackId
  feedbackForm.originalActualStartAt = actualStartAt
  feedbackForm.originalActualEndAt = actualEndAt
  feedbackRecords.value = await listSitterFeedback()
  return feedbackId
}

async function saveFeedbackDraft() {
  errorMessage.value = ''
  noticeMessage.value = ''
  saving.value = true
  try {
    await persistFeedbackDraft()
    noticeMessage.value = 'Draft saved. You can continue editing it until you submit.'
  } catch (error) {
    errorMessage.value =
      error instanceof Error ? error.message : 'Could not save your feedback draft.'
  } finally {
    saving.value = false
  }
}

async function discardFeedbackDraft(entry: SitterFeedback) {
  if (entry.feedback_status !== 'draft') return
  if (
    !window.confirm(
      `Discard the unsubmitted feedback draft for ${entry.dog_name}? This cannot be undone.`,
    )
  ) {
    return
  }

  errorMessage.value = ''
  noticeMessage.value = ''
  saving.value = true
  try {
    await discardSitterFeedbackDraft(entry.id)
    if (entry.request_id) autoOpenedFeedbackRequestIds.add(entry.request_id)
    await refreshData()
    noticeMessage.value = 'Unsubmitted feedback draft discarded.'
  } catch (error) {
    errorMessage.value =
      error instanceof Error ? error.message : 'Could not discard this feedback draft.'
  } finally {
    saving.value = false
  }
}

async function submitFeedback() {
  errorMessage.value = ''
  noticeMessage.value = ''
  const requiredTextFields = [
    feedbackForm.sitterName,
    feedbackForm.adjustmentNotes,
    feedbackForm.childrenPetsNotes,
    feedbackForm.groomingNotes,
    feedbackForm.greetingNotes,
    feedbackForm.publicConfidenceNotes,
    feedbackForm.furnitureNotes,
    feedbackForm.bathroomNotes,
    feedbackForm.biggestIssue,
    feedbackForm.overallBehavior,
    feedbackForm.additionalComments,
  ]
  if (requiredTextFields.some((value) => !value.trim())) {
    errorMessage.value = 'Complete every required feedback field before submitting.'
    return
  }
  if (!feedbackForm.doorwayWaited || !feedbackForm.doorwayBolted) {
    errorMessage.value = 'Answer both doorway behavior questions.'
    return
  }

  saving.value = true
  try {
    getFeedbackTimeInput(true)
    const feedbackId = await persistFeedbackDraft()
    await submitSitterFeedbackDraft(feedbackId)
    feedbackDialog.value = false
    noticeMessage.value = 'Feedback submitted. It is now locked while the Raiser reviews it.'
    await refreshData()
  } catch (error) {
    errorMessage.value =
      error instanceof Error ? error.message : 'Could not submit your sitter feedback.'
  } finally {
    saving.value = false
  }
}

function openHistoryAdjustment(entry: SitterFeedback) {
  selectedHistoryFeedback.value = entry
  historyAdjustmentDialog.value = true
}

function openFeedbackForReview(request: RequestWithDetails) {
  openDogFeedback(request.dog_id)
}

function openDogFeedback(dogId: string) {
  void router.push({ name: 'dog-feedback', params: { dogId } })
}

function openFeedbackForHistory(entry: SitterFeedback) {
  if (!entry.request_id) {
    openUnscheduledFeedbackDialog(entry)
    return
  }
  const request = myRequests.value.find((candidate) => candidate.id === entry.request_id)
  if (!request) {
    errorMessage.value = 'The scheduled sitting for this draft could not be found.'
    return
  }
  openFeedbackDialog(request)
}

watch(
  [currentTime, myRequests, feedbackRecords],
  () => {
    if (
      !isSitter.value ||
      feedbackDialog.value ||
      requestDialog.value ||
      availabilityDialog.value ||
      sitterSheetDialog.value ||
      document.visibilityState !== 'visible'
    ) {
      return
    }
    const activeRequest = myRequests.value.find(
      (request) =>
        canOpenFeedback(request) && !autoOpenedFeedbackRequestIds.has(request.id),
    )
    if (activeRequest) openFeedbackDialog(activeRequest)
  },
  { deep: true },
)

function canCancel(request: RequestWithDetails) {
  const isParty =
    request.sitter_user_id === authUser.value?.id ||
    request.raiser_user_ids.includes(authUser.value?.id ?? '') ||
    isMaster.value
  return (
    isParty &&
    (request.status === 'pending' || request.status === 'accepted') &&
    !request.completed_at &&
    new Date(request.request_start_at).getTime() > currentTime.value
  )
}

function canManagerRemove(request: RequestWithDetails) {
  return (
    request.status === 'accepted' &&
    (isMaster.value || request.raiser_user_ids.includes(authUser.value?.id ?? ''))
  )
}

function canMarkSittingNotHeld(request: RequestWithDetails) {
  return (
    canManagerRemove(request) &&
    !request.completed_at &&
    request.feedback_status === null &&
    new Date(request.request_end_at).getTime() <= currentTime.value
  )
}

function statusLabel(request: RequestWithDetails) {
  if (request.status === 'canceled' && request.cancellation_reason === 'not_held') {
    return 'Not held'
  }
  if (request.status === 'canceled' && request.completed_at) return 'Removed after completion'
  if (request.completed_at) return 'Completed'
  if (
    request.status === 'accepted' &&
    new Date(request.request_start_at).getTime() <= currentTime.value &&
    new Date(request.request_end_at).getTime() > currentTime.value
  ) {
    return 'Currently sitting'
  }
  if (
    request.status === 'accepted' &&
    new Date(request.request_end_at).getTime() <= currentTime.value
  ) {
    return 'Past scheduled end'
  }
  return {
    pending: 'Awaiting Raiser',
    accepted: 'Accepted',
    declined: 'Declined',
    canceled: 'Canceled',
  }[request.status]
}

function requestPartyLabel(request: RequestWithDetails, received: boolean) {
  if (received) return `Requested by ${request.sitter_name}`
  return `Raisers: ${request.raiser_names || request.raiser_name}`
}

onMounted(() => {
  clockInterval = setInterval(() => {
    currentTime.value = Date.now()
  }, 30_000)
  void refreshData()
})

onUnmounted(() => {
  if (clockInterval) clearInterval(clockInterval)
  releaseSitterSheetPreview()
})
</script>

<template>
  <main class="sheet-page">
    <v-container class="sheet-container">
      <header class="sheet-header">
        <div>
          <p class="eyebrow">Collar Scholars · Sitting schedule</p>
          <h1>Service dog sitting</h1>
          <p class="header-copy">
            Request the part of a time block you can cover. Your requested time is held while the
            Raiser reviews it.
          </p>
        </div>
        <div class="sheet-header-actions">
          <v-btn
            v-if="isMaster"
            to="/portal"
            variant="text"
            prepend-icon="mdi-arrow-left"
          >
            Back to portal
          </v-btn>
          <div class="role-badge">
            {{ authProfile?.display_name || authProfile?.email }}
            <span>{{
              role === 'master'
                ? 'Master'
                : role === 'raiser'
                  ? 'Raiser'
                  : role === 'sitter'
                    ? 'Sitter'
                    : 'Member'
            }}</span>
          </div>
        </div>
      </header>

      <v-alert v-if="errorMessage" type="error" variant="tonal" class="mb-4">
        {{ errorMessage }}
      </v-alert>
      <v-alert v-if="noticeMessage" type="success" variant="tonal" class="mb-4">
        {{ noticeMessage }}
      </v-alert>
      <v-alert v-if="isRaiser && !dogs.length" type="info" variant="tonal" class="mb-4">
        You don’t have an active dog assignment yet. Ask a Master to assign you to a dog before
        posting availability.
      </v-alert>

      <div class="sheet-toolbar">
        <v-tabs v-model="tab" color="primary" class="sheet-tabs">
          <v-tab value="available">Available</v-tab>
          <v-tab value="my-requests">My requests</v-tab>
          <v-tab v-if="isSitter" value="history">History</v-tab>
          <v-tab v-if="canManage" value="received">
            {{ isMaster ? 'Sitting history' : 'Requests for me' }}
            <v-badge
              v-if="pendingReceivedCount"
              :content="pendingReceivedCount"
              color="error"
              inline
            />
          </v-tab>
        </v-tabs>
        <v-btn
          v-if="isRaiser && tab === 'available'"
          color="primary"
          rounded="pill"
          prepend-icon="mdi-plus"
          :disabled="!dogs.length"
          @click="openCreateAvailability"
        >
          Post availability
        </v-btn>
      </div>

      <v-window v-model="tab">
        <v-window-item value="available">
          <section v-if="isRaiser && dogs.length" class="sitter-sheet-manager">
            <div class="sitter-sheet-heading">
              <div>
                <h2>Sitter sheets</h2>
                <p>
                  Upload a PDF with the dog’s care notes and training details. Maximum size: 5 MB.
                </p>
              </div>
            </div>
            <v-alert v-if="sitterSheetError" type="error" variant="tonal" class="mb-4">
              {{ sitterSheetError }}
            </v-alert>
            <v-alert v-if="sitterSheetNotice" type="success" variant="tonal" class="mb-4">
              {{ sitterSheetNotice }}
            </v-alert>
            <div class="sitter-sheet-list">
              <div v-for="dog in dogs" :key="dog.id" class="sitter-sheet-row">
                <div class="sitter-sheet-status">
                  <strong>{{ dog.name }}</strong>
                  <span>
                    {{
                      sitterSheetDogIds.has(dog.id) ? 'Current PDF uploaded' : 'No sheet uploaded'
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
                      ? 'PDF only, up to 5 MB. Uploading a new PDF replaces the current sheet.'
                      : 'PDF only, up to 5 MB.'
                  "
                  persistent-hint
                  prepend-icon="mdi-file-pdf-box"
                  variant="outlined"
                  density="compact"
                  hide-details="auto"
                />
                <div class="sitter-sheet-actions">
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
            </div>
          </section>
          <section v-if="isRaiser" class="availability-view-switch">
            <div>
              <strong>Availability view</strong>
              <p>Browse open times or manage the blocks you’ve posted.</p>
            </div>
            <v-btn-toggle
              v-model="raiserAvailabilityView"
              color="primary"
              mandatory
              divided
              class="availability-view-toggle"
            >
              <v-btn value="finder" prepend-icon="mdi-view-agenda-outline">Browse times</v-btn>
              <v-btn value="manage" prepend-icon="mdi-pencil-outline">Manage schedule</v-btn>
            </v-btn-toggle>
          </section>
          <div v-if="loading" class="empty-state">Loading availability…</div>
          <div v-else-if="!blocksWithAvailability.length" class="empty-state">
            No open sitting times right now. Check back later.
          </div>
          <section
            v-else-if="isSitter || (isRaiser && raiserAvailabilityView === 'finder')"
            class="availability-finder"
          >
            <header class="finder-heading">
              <div>
                <p class="finder-eyebrow">Sitter schedule</p>
                <h2>Find a time that works</h2>
                <p>Every open window is sorted by date and time across all dogs.</p>
              </div>
              <div class="finder-summary">
                <strong>{{ filteredSitterSlots.length }}</strong>
                <span>
                  open {{ filteredSitterSlots.length === 1 ? 'window' : 'windows' }}
                  <template v-if="groupedSitterSlots.length">
                    · {{ groupedSitterSlots.length }}
                    {{ groupedSitterSlots.length === 1 ? 'date' : 'dates' }}
                  </template>
                </span>
              </div>
            </header>

            <div class="finder-filters">
              <v-select
                v-model="availabilityDogFilter"
                :items="sitterDogOptions"
                label="Dog"
                variant="outlined"
                density="comfortable"
                hide-details
              />
              <v-select
                v-model="availabilityDateFilter"
                :items="sitterDateOptions"
                label="Date"
                variant="outlined"
                density="comfortable"
                hide-details
              />
              <v-btn
                v-if="availabilityDogFilter !== 'all' || availabilityDateFilter !== 'all'"
                variant="text"
                prepend-icon="mdi-filter-remove-outline"
                class="clear-filters"
                @click="clearAvailabilityFilters"
              >
                Clear filters
              </v-btn>
            </div>

            <div v-if="!filteredSitterSlots.length" class="finder-empty">
              <v-icon icon="mdi-calendar-search-outline" size="32" />
              <strong>No open times match those filters.</strong>
              <span>Try another dog or date to see more options.</span>
            </div>

            <div v-else class="finder-days">
              <section
                v-for="group in groupedSitterSlots"
                :key="group.dateKey"
                class="finder-day"
              >
                <header class="finder-day-heading">
                  <div>
                    <p>Available on</p>
                    <h3>{{ formatDate(`${group.dateKey}T12:00:00.000Z`) }}</h3>
                  </div>
                  <span class="day-count">
                    {{ group.slots.length }} {{ group.slots.length === 1 ? 'window' : 'windows' }}
                  </span>
                </header>

                <div class="finder-slot-list">
                  <article
                    v-for="slot in group.slots"
                    :key="`${slot.block.id}-${slot.interval.startsAt}-${slot.interval.endsAt}`"
                    class="finder-slot"
                  >
                    <div class="slot-time">
                      <strong>{{ formatTime(slot.interval.startsAt) }}</strong>
                      <span>to</span>
                      <strong>{{ formatTime(slot.interval.endsAt) }}</strong>
                      <small>
                        {{ formatOpenDuration(slot.interval.startsAt, slot.interval.endsAt) }}
                      </small>
                    </div>
                    <div class="slot-dog">
                      <div>
                        <h4>{{ slot.block.dog_name }}</h4>
                        <p>
                          {{
                            myDogIds.has(slot.block.dog_id)
                              ? 'Your assigned dog'
                              : 'Open for a sitting'
                          }}
                        </p>
                      </div>
                      <span v-if="slot.block.high_priority" class="priority-pill">Priority</span>
                    </div>
                    <v-btn
                      v-if="!myDogIds.has(slot.block.dog_id)"
                      color="primary"
                      rounded="pill"
                      prepend-icon="mdi-calendar-check-outline"
                      class="slot-request"
                      @click="openRequestDialog(slot.interval)"
                    >
                      Request time
                    </v-btn>
                  </article>
                </div>
              </section>
            </div>
          </section>
          <div v-else class="availability-list">
            <article
              v-for="entry in blocksWithAvailability"
              :key="entry.block.id"
              class="availability-card"
            >
              <header class="availability-card-header">
                <div>
                  <div class="dog-line">
                    <h2>{{ entry.block.dog_name }}</h2>
                    <span v-if="entry.block.high_priority" class="priority-pill">Priority</span>
                    <span v-if="myDogIds.has(entry.block.dog_id)" class="owner-pill">
                      Your assigned dog
                    </span>
                  </div>
                  <p>
                    {{ formatDate(entry.block.starts_at) }} ·
                    {{ formatTime(entry.block.starts_at) }}–{{ formatTime(entry.block.ends_at) }}
                  </p>
                </div>
                <div
                  v-if="canManage && (isMaster || myDogIds.has(entry.block.dog_id))"
                  class="availability-actions"
                >
                  <v-btn
                    icon="mdi-pencil"
                    variant="text"
                    aria-label="Edit availability"
                    :disabled="entry.activeRequests.length > 0"
                    @click="openEditAvailability(entry.block)"
                  />
                  <v-btn
                    icon="mdi-delete-outline"
                    variant="text"
                    color="error"
                    aria-label="Remove availability"
                    :disabled="entry.activeRequests.length > 0"
                    @click="removeAvailability(entry.block)"
                  />
                </div>
              </header>

              <div v-if="entry.intervals.length" class="open-intervals">
                <div
                  v-for="interval in entry.intervals"
                  :key="`${interval.startsAt}-${interval.endsAt}`"
                  class="open-interval"
                >
                  <span>
                    {{ formatTime(interval.startsAt) }}–{{ formatTime(interval.endsAt) }}
                    <small
                      >{{
                        (
                          (new Date(interval.endsAt).getTime() -
                            new Date(interval.startsAt).getTime()) /
                          3_600_000
                        )
                          .toFixed(2)
                          .replace(/0+$/, '')
                          .replace(/\.$/, '')
                      }}
                      hours open</small
                    >
                  </span>
                  <v-btn
                    v-if="!myDogIds.has(entry.block.dog_id)"
                    color="primary"
                    variant="tonal"
                    rounded="pill"
                    size="small"
                    @click="openRequestDialog(interval)"
                  >
                    Request time
                  </v-btn>
                </div>
              </div>
              <div v-if="entry.activeRequests.length" class="claimed-copy">
                <p>
                  {{
                    entry.activeRequests.length === 1
                      ? 'A sitting request is'
                      : 'Sitting requests are'
                  }}
                  currently pending or accepted. Resolve
                  {{ entry.activeRequests.length === 1 ? 'it' : 'them' }}
                  before editing this availability.
                </p>
                <div
                  v-for="request in entry.activeRequests"
                  :key="request.id"
                  class="availability-request"
                >
                  <span>
                    {{ request.status === 'accepted' ? 'Accepted' : 'Pending' }} ·
                    {{ request.sitter_name }} ·
                    {{ formatRequestRange(request.request_start_at, request.request_end_at) }}
                  </span>
                  <v-btn
                    v-if="canMarkSittingNotHeld(request)"
                    color="error"
                    variant="text"
                    size="small"
                    :loading="saving"
                    @click="markSittingNotHeld(request)"
                  >
                    Mark not held
                  </v-btn>
                  <v-btn
                    v-else-if="canManagerRemove(request)"
                    color="error"
                    variant="text"
                    size="small"
                    :loading="saving"
                    @click="cancelRequest(request, true)"
                  >
                    Remove sitting
                  </v-btn>
                  <v-btn
                    v-else-if="canManage"
                    variant="text"
                    size="small"
                    @click="tab = 'received'"
                  >
                    Review request
                  </v-btn>
                </div>
              </div>
              <p v-else-if="!entry.intervals.length" class="claimed-copy">
                No open time remains in this availability block.
              </p>
            </article>
          </div>
        </v-window-item>

        <v-window-item value="my-requests">
          <div v-if="loading" class="empty-state">Loading your requests…</div>
          <div v-else-if="!myRequests.length" class="empty-state">
            You haven’t requested a sitting time yet.
          </div>
          <div v-else class="request-list">
            <article v-for="request in myRequests" :key="request.id" class="request-card">
              <div class="request-copy">
                <div class="request-title">
                  <h2>{{ request.dog_name }}</h2>
                  <span class="status-pill" :class="`status-${request.status}`">
                    {{ statusLabel(request) }}
                  </span>
                </div>
                <p>{{ requestPartyLabel(request, false) }}</p>
                <p>
                  {{ formatDate(request.request_start_at) }} ·
                  {{ formatTime(request.request_start_at) }}–{{
                    formatTime(request.request_end_at)
                  }}
                </p>
                <p v-if="request.completed_at && request.actual_start_at && request.actual_end_at">
                  Actual sitting: {{ formatDateTime(request.actual_start_at) }}–{{
                    formatDateTime(request.actual_end_at)
                  }}
                </p>
                <div
                  v-if="
                    request.status === 'accepted' &&
                    request.sitter_user_id === authUser?.id &&
                    request.raiser_contacts?.length
                  "
                  class="request-contact-details"
                >
                  <h3>Raiser contact information</h3>
                  <p>
                    Contact the Raiser to let them know you have accepted this timeslot.
                  </p>
                  <div
                    v-for="contact in request.raiser_contacts"
                    :key="contact.user_id"
                    class="contact-person"
                  >
                    <strong>{{ contact.name }}</strong>
                    <a class="contact-link" :href="`mailto:${contact.email}`">
                      {{ contact.email }}
                    </a>
                    <a v-if="contact.phone" class="contact-link" :href="phoneHref(contact.phone)">
                      {{ contact.phone }}
                    </a>
                    <span v-else class="contact-missing">No phone number provided.</span>
                  </div>
                </div>
                <p
                  v-if="
                    request.status === 'accepted' &&
                    request.sitter_user_id === authUser?.id &&
                    !sitterSheetDogIds.has(request.dog_id)
                  "
                  class="contact-missing"
                >
                  No sitter sheet has been uploaded for this dog yet.
                </p>
                <p v-if="feedbackForRequest(request.id)?.feedback_status === 'draft'">
                  Your feedback draft is saved and can be continued.
                </p>
                <p
                  v-if="
                    isSitter &&
                    request.status === 'accepted' &&
                    request.sitter_user_id === authUser?.id &&
                    new Date(request.request_start_at).getTime() > currentTime
                  "
                  class="contact-missing"
                >
                  Sitter feedback opens when the sitting begins.
                </p>
                <p v-if="feedbackForRequest(request.id)?.feedback_status === 'submitted'">
                  Feedback submitted and waiting for Raiser approval.
                </p>
                <p v-if="feedbackForRequest(request.id)?.feedback_status === 'approved'">
                  Feedback approved by
                  {{ feedbackForRequest(request.id)?.approved_by_name || 'a Raiser or Master' }}.
                </p>
              </div>
              <div class="request-actions">
                <template
                  v-if="
                    isSitter &&
                    request.status === 'accepted' &&
                    request.sitter_user_id === authUser?.id &&
                    sitterSheetDogIds.has(request.dog_id)
                  "
                >
                  <v-btn
                    variant="tonal"
                    rounded="pill"
                    :loading="viewingSitterSheetDogId === request.dog_id"
                    @click="viewRequestSitterSheet(request)"
                  >
                    View sitter sheet
                  </v-btn>
                  <v-btn
                    variant="outlined"
                    rounded="pill"
                    :loading="downloadingSitterSheetDogId === request.dog_id"
                    @click="downloadRequestSitterSheet(request)"
                  >
                    Download PDF
                  </v-btn>
                </template>
                <v-btn
                  v-if="canOpenFeedback(request)"
                  color="primary"
                  variant="tonal"
                  rounded="pill"
                  :loading="saving"
                  @click="openFeedbackDialog(request)"
                >
                  {{
                    feedbackForRequest(request.id)?.feedback_status === 'draft'
                      ? 'Continue feedback'
                      : 'Open sitter feedback'
                  }}
                </v-btn>
                <v-btn
                  v-if="canCancel(request)"
                  color="error"
                  variant="text"
                  :loading="saving"
                  @click="cancelRequest(request)"
                >
                  Cancel sitting
                </v-btn>
              </div>
            </article>
          </div>
        </v-window-item>

        <v-window-item v-if="isSitter" value="history">
          <div class="history-heading">
            <div>
              <p class="eyebrow">Your sitting records</p>
              <h2>Feedback history</h2>
            </div>
            <v-btn
              color="primary"
              variant="tonal"
              rounded="pill"
              prepend-icon="mdi-plus"
              :disabled="!dogs.length"
              @click="openUnscheduledFeedbackDialog()"
            >
              Log an unscheduled sitting
            </v-btn>
          </div>
          <p class="muted-copy">
            Save a draft while you work. Submitting locks your answers until a Raiser approves them.
          </p>
          <div v-if="!myFeedbackHistory.length" class="empty-state">
            No feedback forms yet. Use the button above to record an unscheduled sitting.
          </div>
          <div v-else class="request-list">
            <article
              v-for="entry in myFeedbackHistory"
              :key="entry.id"
              class="request-card"
            >
              <div class="request-copy">
                <div class="request-title">
                  <h2>{{ entry.dog_name }}</h2>
                  <span class="status-pill" :class="`status-${entry.feedback_status}`">
                    {{
                      entry.feedback_status === 'draft'
                        ? 'Draft'
                        : entry.feedback_status === 'submitted'
                          ? 'Awaiting approval'
                          : 'Approved'
                    }}
                  </span>
                </div>
                <p>
                  {{ formatDateTime(entry.actual_start_at) }}–
                  {{ formatDateTime(entry.actual_end_at) }} ·
                  {{ entry.volunteer_hours }} volunteer hours
                </p>
                <p v-if="entry.feedback_status === 'approved'">
                  Approved by {{ entry.approved_by_name || 'a Raiser or Master' }}.
                </p>
                <p v-if="entry.raiser_adjusted_at" class="adjustment-indicator">
                  The Raiser adjusted your sitting time.
                  <v-btn
                    variant="text"
                    size="small"
                    @click="openHistoryAdjustment(entry)"
                  >
                    View adjustment reason
                  </v-btn>
                </p>
                <p
                  v-if="
                    entry.feedback_status === 'draft' &&
                    entry.request_id &&
                    !canContinueFeedback(entry)
                  "
                  class="contact-missing"
                >
                  This scheduled sitting is closed, so its draft can no longer be submitted.
                </p>
              </div>
              <div class="request-actions">
                <v-btn
                  v-if="entry.feedback_status === 'draft' && canContinueFeedback(entry)"
                  color="primary"
                  variant="tonal"
                  rounded="pill"
                  @click="openFeedbackForHistory(entry)"
                >
                  Continue draft
                </v-btn>
                <v-btn
                  v-if="entry.feedback_status === 'draft'"
                  color="error"
                  variant="text"
                  prepend-icon="mdi-delete-outline"
                  :loading="saving"
                  @click="discardFeedbackDraft(entry)"
                >
                  Discard draft
                </v-btn>
              </div>
            </article>
          </div>
        </v-window-item>

        <v-window-item v-if="canManage" value="received">
          <div v-if="loading" class="empty-state">Loading requests…</div>
          <div v-else-if="!receivedRequests.length" class="empty-state">
            {{
              isMaster
                ? unplannedFeedbackFollowups.length
                  ? 'No scheduled requests; unscheduled feedback follow-ups are listed below.'
                  : 'No sitting requests have been recorded.'
                : 'No sitting requests have been made for your availability.'
            }}
          </div>
          <div v-else class="request-list">
            <article v-for="request in receivedRequests" :key="request.id" class="request-card">
              <div class="request-copy">
                <div class="request-title">
                  <h2>{{ request.dog_name }}</h2>
                  <span class="status-pill" :class="`status-${request.status}`">
                    {{ statusLabel(request) }}
                  </span>
                </div>
                <p>{{ requestPartyLabel(request, true) }}</p>
                <p v-if="isMaster">
                  Sitter: {{ request.sitter_name }} · Raisers: {{ request.raiser_names }}
                </p>
                <p>
                  {{ formatDate(request.request_start_at) }} ·
                  {{ formatTime(request.request_start_at) }}–{{
                    formatTime(request.request_end_at)
                  }}
                </p>
                <p v-if="isMaster && request.status === 'accepted' && !request.completed_at">
                  Sitter sheet status: {{ feedbackStatusLabel(feedbackForRequest(request.id)) }}
                </p>
                <div
                  v-if="
                    request.status === 'accepted' &&
                    (isMaster || request.raiser_user_ids.includes(authUser?.id ?? '')) &&
                    request.sitter_email
                  "
                  class="request-contact-details"
                >
                  <h3>Sitter contact information</h3>
                  <div class="contact-person">
                    <strong>{{ request.sitter_name }}</strong>
                    <a class="contact-link" :href="`mailto:${request.sitter_email}`">
                      {{ request.sitter_email }}
                    </a>
                    <a
                      v-if="request.sitter_phone"
                      class="contact-link"
                      :href="phoneHref(request.sitter_phone)"
                    >
                      {{ request.sitter_phone }}
                    </a>
                    <span v-else class="contact-missing">No phone number provided.</span>
                  </div>
                </div>
                <p v-if="isMaster && request.decided_at">
                  {{ request.status === 'declined' ? 'Declined' : 'Decision recorded' }} by
                  {{ request.decided_by_name || 'a Raiser' }} ·
                  {{ formatDateTime(request.decided_at) }}
                </p>
                <p v-if="request.status === 'canceled' && request.canceled_at">
                  {{
                    request.cancellation_reason === 'not_held'
                      ? 'Marked not held'
                      : request.completed_at
                        ? 'Removed'
                        : 'Canceled'
                  }}
                  by
                  {{ request.canceled_by_name || 'a member' }} ·
                  {{ formatDateTime(request.canceled_at) }}
                </p>
                <p v-if="isMaster && request.completed_at">
                  Confirmed by {{ request.completed_by_name || 'a Raiser' }} ·
                  {{ formatDateTime(request.completed_at) }}
                </p>
                <p v-if="request.completed_at && request.actual_start_at && request.actual_end_at">
                  Actual sitting: {{ formatDateTime(request.actual_start_at) }}–{{
                    formatDateTime(request.actual_end_at)
                  }}
                </p>
              </div>
              <div class="request-actions">
                <v-btn
                  v-if="canMarkSittingNotHeld(request)"
                  color="error"
                  variant="tonal"
                  rounded="pill"
                  :loading="saving"
                  @click="markSittingNotHeld(request)"
                >
                  Mark not held
                </v-btn>
                <template v-if="request.status === 'pending'">
                  <v-btn
                    color="primary"
                    variant="flat"
                    rounded="pill"
                    :loading="saving"
                    @click="handleDecision(request, 'accepted')"
                  >
                    Accept
                  </v-btn>
                  <v-btn
                    variant="text"
                    rounded="pill"
                    :loading="saving"
                    @click="handleDecision(request, 'declined')"
                  >
                    Decline
                  </v-btn>
                </template>
                <v-btn
                  v-if="
                    request.status === 'accepted' &&
                    !request.completed_at &&
                    feedbackForRequest(request.id)?.feedback_status === 'submitted' &&
                    (isMaster || request.raiser_user_ids.includes(authUser?.id ?? ''))
                  "
                  color="primary"
                  variant="tonal"
                  rounded="pill"
                  @click="openFeedbackForReview(request)"
                >
                  Review sitter feedback
                </v-btn>
                <v-btn
                  v-else-if="canCancel(request) && !canManagerRemove(request)"
                  color="error"
                  variant="text"
                  :loading="saving"
                  @click="cancelRequest(request)"
                >
                  Cancel sitting
                </v-btn>
                <v-btn
                  v-if="canManagerRemove(request) && !canMarkSittingNotHeld(request)"
                  color="error"
                  variant="text"
                  :loading="saving"
                  @click="cancelRequest(request, true)"
                >
                  Remove sitting
                </v-btn>
              </div>
            </article>
          </div>
          <section
            v-if="isMaster && unplannedFeedbackFollowups.length"
            class="unplanned-followups"
          >
            <div class="section-title">
              <div>
                <p class="eyebrow">Unscheduled forms</p>
                <h2>Feedback follow-ups</h2>
              </div>
            </div>
            <article
              v-for="entry in unplannedFeedbackFollowups"
              :key="entry.id"
              class="request-card"
            >
              <div class="request-copy">
                <div class="request-title">
                  <h2>{{ entry.dog_name }} · {{ entry.sitter_name }}</h2>
                  <span class="status-pill" :class="`status-${entry.feedback_status}`">
                    {{ feedbackStatusLabel(entry) }}
                  </span>
                </div>
                <p>
                  {{ formatDateTime(entry.actual_start_at) }}–
                  {{ formatDateTime(entry.actual_end_at) }}
                </p>
                <div class="request-contact-details">
                  <h3>Sitter contact information</h3>
                  <a
                    v-if="entry.sitter_email"
                    class="contact-link"
                    :href="`mailto:${entry.sitter_email}`"
                  >
                    {{ entry.sitter_email }}
                  </a>
                  <a
                    v-if="entry.sitter_phone"
                    class="contact-link"
                    :href="phoneHref(entry.sitter_phone)"
                  >
                    {{ entry.sitter_phone }}
                  </a>
                  <span v-if="!entry.sitter_email && !entry.sitter_phone" class="contact-missing">
                    No contact information is available.
                  </span>
                </div>
              </div>
              <div class="request-actions">
                <v-btn
                  v-if="entry.feedback_status === 'submitted'"
                  color="primary"
                  variant="tonal"
                  rounded="pill"
                  @click="openDogFeedback(entry.dog_id)"
                >
                  Review feedback
                </v-btn>
              </div>
            </article>
          </section>
        </v-window-item>
      </v-window>
    </v-container>

    <v-dialog v-model="availabilityDialog" max-width="620">
      <v-card class="dialog-card">
        <v-card-title>{{
          editingBlockId ? 'Edit availability' : 'Post availability'
        }}</v-card-title>
        <v-card-text>
          <p class="dialog-description">
            All times are Central Time. Use 15-minute increments. A block must be at least 30
            minutes and in the future.
          </p>
          <v-select
            v-model="availabilityForm.dogId"
            :items="dogs.map((dog) => ({ title: dog.name, value: dog.id }))"
            label="Dog"
            :disabled="Boolean(editingBlockId)"
            required
            variant="outlined"
          />
          <div class="time-fields">
            <QuarterHourDateTimeField v-model="availabilityForm.startsAt" label="Start" />
            <QuarterHourDateTimeField v-model="availabilityForm.endsAt" label="End" />
          </div>
          <v-checkbox
            v-if="!editingBlockId"
            v-model="availabilityForm.repeatWeekly"
            label="Repeat weekly"
            color="primary"
            hide-details
          />
          <v-text-field
            v-if="availabilityForm.repeatWeekly && !editingBlockId"
            v-model="availabilityForm.repeatUntil"
            label="Repeat through (inclusive)"
            type="date"
            :min="availabilityForm.startsAt.slice(0, 10)"
            hint="Uses the weekday and Central Time hours selected above. Choose the same date for Start and End."
            persistent-hint
            required
            variant="outlined"
          />
          <v-checkbox
            v-model="availabilityForm.highPriority"
            label="Mark as a priority sitting need"
            color="primary"
            hide-details
          />
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="availabilityDialog = false">Cancel</v-btn>
          <v-btn color="primary" rounded="pill" :loading="saving" @click="saveAvailability">
            {{
              availabilityForm.repeatWeekly && !editingBlockId
                ? 'Create weekly schedule'
                : 'Save availability'
            }}
          </v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>

    <v-dialog v-model="feedbackDialog" max-width="760" scrollable>
      <v-card class="dialog-card">
        <v-card-title>
          {{ selectedFeedbackRequest ? 'Sitter feedback' : 'Unscheduled sitting feedback' }}
        </v-card-title>
        <v-card-text>
          <p v-if="selectedFeedbackRequest" class="dialog-description">
            {{ selectedFeedbackRequest.dog_name }} · scheduled for
            {{ formatDate(selectedFeedbackRequest.request_start_at) }}. This feedback is shared with
            the dog’s assigned Raisers and Masters.
          </p>
          <v-select
            v-else
            v-model="feedbackForm.dogId"
            :items="dogs.map((dog) => ({ title: dog.name, value: dog.id }))"
            label="Dog"
            required
            variant="outlined"
          />
          <v-alert type="warning" variant="tonal" density="compact" class="mb-4">
            Save a draft as you work. Submitting locks your answers; the Raiser may adjust only the
            sitting time before approval. Volunteer hours are calculated from the actual start and
            end times.
          </v-alert>
          <p class="feedback-question">What is your name?</p>
          <v-text-field
            v-model="feedbackForm.sitterName"
            label="Name"
            aria-label="What is your name?"
            maxlength="120"
            required
            variant="outlined"
          />
          <p class="feedback-question">When did you actually start and finish sitting?</p>
          <div class="time-fields">
            <QuarterHourDateTimeField v-model="feedbackForm.actualStartsAt" label="Actual start" />
            <QuarterHourDateTimeField v-model="feedbackForm.actualEndsAt" label="Actual end" />
          </div>
          <p class="validation-hint">
            Enter actual times in 15-minute increments. You can record a time outside the scheduled
            Sitter Sheet interval.
          </p>
          <p v-if="feedbackEndTime && feedbackEndTime > currentTime" class="validation-hint">
            Submit will be available after the actual sitting end time.
          </p>
          <p class="feedback-question">Volunteer hours (calculated from actual time)</p>
          <v-text-field
            :model-value="feedbackHours ?? ''"
            label="Hours"
            aria-label="Volunteer hours calculated from actual sitting time"
            readonly
            hint="Calculated from the actual start and end times."
            persistent-hint
            variant="outlined"
          />
          <p class="feedback-question">
            How did the puppy adjust in the first few hours? As the days passed?
          </p>
          <v-textarea
            v-model="feedbackForm.adjustmentNotes"
            label="Your answer"
            aria-label="How did the puppy adjust in the first few hours? As the days passed?"
            required
            rows="3"
            variant="outlined"
          />
          <p class="feedback-question">How did the puppy interact with children and other pets?</p>
          <v-textarea
            v-model="feedbackForm.childrenPetsNotes"
            label="Your answer"
            aria-label="How did the puppy interact with children and other pets?"
            required
            rows="3"
            variant="outlined"
          />
          <p class="feedback-question">How was the puppy during grooming sessions?</p>
          <v-textarea
            v-model="feedbackForm.groomingNotes"
            label="Your answer"
            aria-label="How was the puppy during grooming sessions?"
            required
            rows="3"
            variant="outlined"
          />
          <p class="feedback-question">
            How was the puppy's greeting behavior with people and other dogs?
          </p>
          <v-textarea
            v-model="feedbackForm.greetingNotes"
            label="Your answer"
            aria-label="How was the puppy's greeting behavior with people and other dogs?"
            required
            rows="3"
            variant="outlined"
          />
          <p class="feedback-question">Was the puppy confident in public? If not, explain.</p>
          <v-textarea
            v-model="feedbackForm.publicConfidenceNotes"
            label="Your answer"
            aria-label="Was the puppy confident in public? If not, explain."
            required
            rows="3"
            variant="outlined"
          />
          <p class="feedback-question">Did the puppy wait at doorways?</p>
          <v-select
            v-model="feedbackForm.doorwayWaited"
            label="Select yes or no"
            aria-label="Did the puppy wait at doorways?"
            :items="['Yes', 'No']"
            required
            variant="outlined"
          />
          <p class="feedback-question">Did the puppy bolt through a doorway?</p>
          <v-select
            v-model="feedbackForm.doorwayBolted"
            label="Select yes or no"
            aria-label="Did the puppy bolt through a doorway?"
            :items="[
              { title: 'Yes', value: 'Yes, they bolted through' },
              { title: 'No', value: 'No, they did not bolt through' },
            ]"
            required
            variant="outlined"
          />
          <p class="feedback-question">
            Did the puppy jump on beds or furniture without being asked? If so, what was the
            situation?
          </p>
          <v-textarea
            v-model="feedbackForm.furnitureNotes"
            label="Your answer"
            aria-label="Did the puppy jump on beds or furniture without being asked? If so, what was the situation?"
            required
            rows="3"
            variant="outlined"
          />
          <p class="feedback-question">
            How many times did the puppy go to the bathroom? Were there any accidents? (estimate is
            fine)
          </p>
          <v-textarea
            v-model="feedbackForm.bathroomNotes"
            label="Your answer"
            aria-label="How many times did the puppy go to the bathroom? Were there any accidents? (estimate is fine)"
            required
            rows="3"
            variant="outlined"
          />
          <p class="feedback-question">What was the biggest issue you had?</p>
          <v-textarea
            v-model="feedbackForm.biggestIssue"
            label="Your answer"
            aria-label="What was the biggest issue you had?"
            required
            rows="3"
            variant="outlined"
          />
          <p class="feedback-question">
            How would you describe the puppy's overall behavior at your home? In public?
          </p>
          <v-textarea
            v-model="feedbackForm.overallBehavior"
            label="Your answer"
            aria-label="How would you describe the puppy's overall behavior at your home? In public?"
            required
            rows="3"
            variant="outlined"
          />
          <p class="feedback-question">Any other comments for the Puppy Raiser?</p>
          <v-textarea
            v-model="feedbackForm.additionalComments"
            label="Your answer"
            aria-label="Any other comments for the Puppy Raiser?"
            required
            rows="3"
            variant="outlined"
          />
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="feedbackDialog = false">Cancel</v-btn>
          <v-btn variant="tonal" rounded="pill" :loading="saving" @click="saveFeedbackDraft">
            Save draft
          </v-btn>
          <v-btn
            color="primary"
            rounded="pill"
            :loading="saving"
            :disabled="!feedbackCanSubmit"
            @click="submitFeedback"
          >
            Submit for approval
          </v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>

    <v-dialog v-model="historyAdjustmentDialog" max-width="520">
      <v-card class="dialog-card">
        <v-card-title>Raiser time adjustment</v-card-title>
        <v-card-text v-if="selectedHistoryFeedback">
          <p>
            Submitted:
            {{
              formatDateTime(
                selectedHistoryFeedback.submitted_start_at ??
                  selectedHistoryFeedback.actual_start_at,
              )
            }}–
            {{
              formatDateTime(
                selectedHistoryFeedback.submitted_end_at ??
                  selectedHistoryFeedback.actual_end_at,
              )
            }}
          </p>
          <p>
            Approved:
            {{ formatDateTime(selectedHistoryFeedback.actual_start_at) }}–
            {{ formatDateTime(selectedHistoryFeedback.actual_end_at) }}
          </p>
          <p>
            Adjusted by {{ selectedHistoryFeedback.raiser_adjusted_by_name || 'a Raiser' }}.
          </p>
          <v-alert type="info" variant="tonal">
            {{ selectedHistoryFeedback.raiser_adjustment_reason }}
          </v-alert>
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="historyAdjustmentDialog = false">Close</v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>

    <v-dialog v-model="requestDialog" max-width="620">
      <v-card class="dialog-card">
        <v-card-title>Request sitting time</v-card-title>
        <v-card-text>
          <p v-if="selectedInterval" class="dialog-description">
            {{ selectedInterval.block.dog_name }} · {{ formatDate(selectedInterval.startsAt) }} ·
            Available {{ formatTime(selectedInterval.startsAt) }}–{{
              formatTime(selectedInterval.endsAt)
            }}. All times are Central Time. The Raiser must approve your request.
          </p>
          <p class="validation-hint">
            The fields start filled with the full available slot. Adjust them if you need a shorter
            time.
          </p>
          <div class="time-fields">
            <QuarterHourDateTimeField v-model="requestForm.startsAt" label="I can start" />
            <QuarterHourDateTimeField v-model="requestForm.endsAt" label="I can stay until" />
          </div>
          <p class="validation-hint">
            Choose at least 30 minutes within the available time, in 15-minute increments.
          </p>
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="requestDialog = false">Cancel</v-btn>
          <v-btn color="primary" rounded="pill" :loading="saving" @click="submitRequest">
            Send request
          </v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>

    <v-dialog v-model="sitterSheetDialog" max-width="1000">
      <v-card class="dialog-card sitter-sheet-viewer-card">
        <v-card-title>{{ viewingSitterSheetName }} sitter sheet</v-card-title>
        <v-card-text class="sitter-sheet-viewer-content">
          <iframe
            v-if="sitterSheetObjectUrl"
            :src="sitterSheetObjectUrl"
            :title="`${viewingSitterSheetName} sitter sheet PDF`"
            class="sitter-sheet-viewer"
          />
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="sitterSheetDialog = false">Close</v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>
  </main>
</template>

<style scoped>
.sheet-page {
  min-height: 82vh;
  padding: 46px 0 80px;
  background:
    radial-gradient(ellipse at 92% 0%, rgba(244, 201, 93, 0.13), transparent 30rem),
    var(--color-background);
}

.sheet-container {
  max-width: 1080px !important;
}

.sheet-header,
.sheet-toolbar,
.availability-card-header,
.dog-line,
.request-title,
.request-card {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 16px;
}

.sheet-header {
  margin-bottom: 30px;
}

.sheet-header-actions {
  display: flex;
  flex: 0 0 auto;
  flex-wrap: wrap;
  align-items: center;
  justify-content: flex-end;
  gap: 10px;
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

.header-copy {
  max-width: 650px;
  margin-top: 10px;
  color: var(--color-muted);
  line-height: 1.65;
}

.role-badge {
  display: grid;
  flex: 0 0 auto;
  gap: 3px;
  padding: 11px 16px;
  border: 1px solid var(--color-border);
  border-radius: 14px;
  background: #fff;
  color: var(--color-heading);
  font-size: 0.86rem;
  font-weight: 700;
}

.role-badge span {
  color: var(--color-muted);
  font-size: 0.75rem;
  font-weight: 600;
  text-transform: capitalize;
}

.sheet-toolbar {
  flex-wrap: wrap;
  margin: 0 0 22px;
  padding-bottom: 8px;
  border-bottom: 1px solid var(--color-border);
}

.sheet-tabs {
  flex: 1 1 auto;
}

.availability-list,
.request-list {
  display: grid;
  gap: 16px;
}

.availability-finder {
  display: grid;
  gap: 22px;
  margin-bottom: 20px;
  padding: clamp(18px, 3vw, 28px);
  border: 1px solid var(--color-border);
  border-radius: 22px;
  background:
    radial-gradient(ellipse at 100% 0%, rgba(244, 201, 93, 0.13), transparent 25rem),
    #fff;
  box-shadow: 0 12px 30px rgba(20, 43, 69, 0.06);
}

.availability-view-switch {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 18px;
  margin-bottom: 20px;
  padding: 16px 20px;
  border: 1px solid var(--color-border);
  border-radius: 16px;
  background: #fff;
}

.availability-view-switch strong {
  color: var(--color-heading);
}

.availability-view-switch p {
  margin-top: 4px;
  color: var(--color-muted);
  font-size: 0.86rem;
}

.availability-view-toggle {
  flex: 0 0 auto;
}

.finder-heading,
.finder-day-heading {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 18px;
}

.finder-eyebrow {
  margin-bottom: 5px;
  color: var(--color-accent);
  font-size: 0.75rem;
  font-weight: 800;
  letter-spacing: 0.12em;
  text-transform: uppercase;
}

.finder-heading h2 {
  font-size: clamp(1.45rem, 3vw, 1.9rem);
}

.finder-heading p:not(.finder-eyebrow) {
  margin-top: 6px;
  color: var(--color-muted);
  line-height: 1.5;
}

.finder-summary {
  display: grid;
  flex: 0 0 auto;
  justify-items: center;
  min-width: 100px;
  padding: 10px 16px;
  border: 1px solid rgba(20, 43, 69, 0.08);
  border-radius: 16px;
  background: rgba(255, 255, 255, 0.8);
}

.finder-summary strong {
  color: var(--color-heading);
  font-size: 1.5rem;
  line-height: 1.1;
}

.finder-summary span {
  margin-top: 4px;
  color: var(--color-muted);
  font-size: 0.75rem;
  text-align: center;
}

.finder-filters {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr)) auto;
  align-items: center;
  gap: 12px;
  padding: 14px;
  border: 1px solid var(--color-border);
  border-radius: 16px;
  background: rgba(248, 250, 252, 0.82);
}

.finder-filters :deep(.v-input) {
  min-width: 0;
}

.clear-filters {
  white-space: nowrap;
}

.finder-days {
  display: grid;
  gap: 20px;
}

.finder-day {
  overflow: hidden;
  border: 1px solid var(--color-border);
  border-radius: 18px;
  background: #fff;
}

.finder-day-heading {
  padding: 16px 20px;
  border-bottom: 1px solid var(--color-border);
  background: #f8fafc;
}

.finder-day-heading p {
  margin-bottom: 3px;
  color: var(--color-muted);
  font-size: 0.75rem;
  font-weight: 700;
  letter-spacing: 0.08em;
  text-transform: uppercase;
}

.finder-day-heading h3 {
  color: var(--color-heading);
  font-size: 1.05rem;
  font-weight: 800;
}

.day-count {
  padding: 6px 10px;
  border-radius: 999px;
  background: #eaf2fa;
  color: var(--color-accent);
  font-size: 0.75rem;
  font-weight: 750;
  white-space: nowrap;
}

.finder-slot-list {
  display: grid;
  padding: 0 16px;
}

.finder-slot {
  display: grid;
  grid-template-columns: minmax(165px, 0.75fr) minmax(150px, 1fr) auto;
  align-items: center;
  gap: 18px;
  padding: 16px 4px;
}

.finder-slot + .finder-slot {
  border-top: 1px solid #edf1f5;
}

.slot-time {
  display: grid;
  grid-template-columns: max-content 22px max-content;
  align-items: baseline;
  gap: 4px;
}

.slot-time strong {
  color: var(--color-heading);
  font-size: 1rem;
  font-variant-numeric: tabular-nums;
  white-space: nowrap;
}

.slot-time > span {
  color: var(--color-muted);
  font-size: 0.78rem;
  text-align: center;
}

.slot-time small {
  grid-column: 1 / -1;
  margin-top: 2px;
  color: var(--color-muted);
  font-size: 0.77rem;
}

.slot-dog {
  display: flex;
  align-items: center;
  gap: 10px;
  min-width: 0;
}

.slot-dog h4 {
  overflow-wrap: anywhere;
  color: var(--color-heading);
  font-size: 0.98rem;
  font-weight: 800;
}

.slot-dog p {
  margin-top: 3px;
  color: var(--color-muted);
  font-size: 0.8rem;
}

.slot-request {
  justify-self: end;
}

.finder-empty {
  display: grid;
  justify-items: center;
  gap: 8px;
  padding: 38px 18px;
  border: 1px dashed var(--color-border);
  border-radius: 16px;
  color: var(--color-muted);
  text-align: center;
}

.finder-empty strong {
  color: var(--color-heading);
}

.sitter-sheet-manager {
  display: grid;
  gap: 16px;
  margin-bottom: 22px;
  padding: 22px 24px;
  border: 1px solid var(--color-border);
  border-radius: 18px;
  background: #fff;
  box-shadow: 0 8px 22px rgba(20, 43, 69, 0.045);
}

.sitter-sheet-heading h2 {
  font-size: 1.2rem;
}

.sitter-sheet-heading p,
.sitter-sheet-status span {
  margin-top: 5px;
  color: var(--color-muted);
  font-size: 0.88rem;
  line-height: 1.5;
}

.sitter-sheet-list {
  display: grid;
  gap: 14px;
}

.sitter-sheet-row {
  display: grid;
  grid-template-columns: minmax(130px, 0.8fr) minmax(200px, 1fr) auto;
  align-items: center;
  gap: 16px;
  padding-top: 14px;
  border-top: 1px solid var(--color-border);
}

.sitter-sheet-status {
  display: grid;
  gap: 2px;
}

.sitter-sheet-status strong {
  color: var(--color-heading);
}

.sitter-sheet-status span {
  margin-top: 0;
}

.sitter-sheet-actions {
  display: flex;
  flex-wrap: wrap;
  justify-content: flex-end;
  gap: 6px;
}

.availability-card,
.request-card {
  padding: 22px 24px;
  border: 1px solid var(--color-border);
  border-radius: 18px;
  background: #fff;
  box-shadow: 0 8px 22px rgba(20, 43, 69, 0.045);
}

.availability-card-header {
  align-items: flex-start;
}

.dog-line {
  justify-content: flex-start;
  flex-wrap: wrap;
}

.dog-line h2,
.request-title h2 {
  font-size: 1.25rem;
}

.availability-card-header p,
.request-copy p {
  margin-top: 6px;
  color: var(--color-muted);
  line-height: 1.5;
}

.priority-pill,
.owner-pill,
.status-pill {
  display: inline-flex;
  align-items: center;
  padding: 5px 10px;
  border-radius: 999px;
  font-size: 0.72rem;
  font-weight: 750;
  white-space: nowrap;
}

.priority-pill {
  color: #885413;
  background: #fff3d3;
}

.owner-pill {
  color: var(--color-accent);
  background: #eaf2fa;
}

.availability-actions {
  display: flex;
  margin: -8px -8px 0 0;
}

.open-intervals {
  display: grid;
  gap: 8px;
  margin-top: 18px;
}

.open-interval {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 14px;
  padding: 12px 14px;
  border: 1px solid #e6edf4;
  border-radius: 12px;
  background: #f8fafc;
  color: var(--color-heading);
  font-weight: 700;
}

.open-interval small {
  display: block;
  margin-top: 3px;
  color: var(--color-muted);
  font-size: 0.78rem;
  font-weight: 500;
}

.claimed-copy,
.validation-hint {
  margin-top: 16px;
  color: var(--color-muted);
  font-size: 0.9rem;
  line-height: 1.55;
}

.availability-request {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  margin-top: 8px;
  padding: 10px 12px;
  border: 1px solid var(--color-border);
  border-radius: 12px;
  background: #f8fafc;
}

.availability-request > span {
  min-width: 0;
  color: var(--color-heading);
  font-weight: 650;
  overflow-wrap: anywhere;
}

@media (max-width: 600px) {
  .availability-view-switch {
    align-items: stretch;
    flex-direction: column;
  }

  .availability-view-toggle {
    display: grid;
    grid-template-columns: repeat(2, minmax(0, 1fr));
    width: 100%;
  }

  .finder-heading,
  .finder-day-heading {
    align-items: flex-start;
  }

  .finder-summary {
    min-width: 78px;
    padding: 8px 10px;
  }

  .finder-filters {
    grid-template-columns: minmax(0, 1fr);
  }

  .clear-filters {
    justify-self: start;
  }

  .finder-day-heading {
    padding: 14px;
  }

  .finder-slot-list {
    padding: 0 14px;
  }

  .finder-slot {
    grid-template-columns: minmax(0, 1fr) auto;
    gap: 10px;
  }

  .slot-dog {
    grid-row: 2;
  }

  .slot-request {
    grid-column: 1 / -1;
    width: 100%;
  }

  .availability-request {
    align-items: flex-start;
    flex-direction: column;
  }
}

@media (max-width: 900px) {
  .sitter-sheet-row {
    grid-template-columns: minmax(120px, 0.7fr) minmax(180px, 1fr);
  }

  .sitter-sheet-actions {
    grid-column: 1 / -1;
    justify-content: flex-start;
  }
}

.request-card {
  align-items: center;
}

.request-copy {
  min-width: 0;
}

.request-contact-details {
  display: grid;
  gap: 8px;
  margin-top: 14px;
  padding: 14px;
  border: 1px solid var(--color-border);
  border-radius: 12px;
  background: var(--color-background-soft);
}

.request-contact-details h3 {
  color: var(--color-heading);
  font-size: 0.98rem;
  font-weight: 750;
}

.contact-person {
  display: grid;
  gap: 4px;
  padding-top: 8px;
  border-top: 1px solid var(--color-border);
}

.contact-person strong {
  color: var(--color-heading);
}

.contact-link {
  width: fit-content;
  color: var(--color-accent);
  overflow-wrap: anywhere;
}

.contact-missing {
  color: var(--color-muted);
  font-size: 0.9rem;
}

.request-title {
  justify-content: flex-start;
  flex-wrap: wrap;
}

.status-pending {
  color: #805a11;
  background: #fff3d3;
}

.status-accepted {
  color: #176345;
  background: #e3f4eb;
}

.status-declined,
.status-canceled {
  color: #6a7583;
  background: #edf1f5;
}

.status-draft {
  color: #805a11;
  background: #fff3d3;
}

.status-submitted {
  color: #245c86;
  background: #e7f2fb;
}

.status-approved {
  color: #176345;
  background: #e3f4eb;
}

.history-heading {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 16px;
  margin-bottom: 12px;
}

.adjustment-indicator {
  display: flex;
  align-items: center;
  flex-wrap: wrap;
  gap: 4px;
  color: var(--color-heading) !important;
}

.unplanned-followups {
  display: grid;
  gap: 12px;
  margin-top: 28px;
}

.request-actions {
  display: flex;
  flex: 0 0 auto;
  flex-wrap: wrap;
  justify-content: flex-end;
  gap: 6px;
}

.empty-state {
  padding: 56px 18px;
  border: 1px dashed var(--color-border-hover);
  border-radius: 18px;
  color: var(--color-muted);
  text-align: center;
}

.dialog-card {
  border-radius: 20px;
}

.sitter-sheet-viewer-content {
  height: min(75vh, 850px);
  padding-top: 0 !important;
}

.sitter-sheet-viewer {
  width: 100%;
  height: 100%;
  min-height: 400px;
  border: 1px solid var(--color-border);
  border-radius: 10px;
}

.dialog-card .v-card-title {
  padding: 24px 24px 12px;
  color: var(--color-heading);
  font-size: 1.35rem;
  font-weight: 800;
}

.dialog-card .v-card-text {
  padding: 12px 24px;
}

.dialog-description {
  margin-bottom: 18px;
  color: var(--color-muted);
  line-height: 1.6;
}

.feedback-question {
  margin: 4px 0 6px;
  color: var(--color-heading);
  font-weight: 650;
  line-height: 1.45;
  overflow-wrap: anywhere;
}

.time-fields {
  display: grid;
  grid-template-columns: 1fr;
  gap: 0;
}

.dialog-card .v-card-actions {
  padding: 12px 24px 22px;
}

@media (max-width: 650px) {
  .sheet-page {
    padding-top: 34px;
  }

  .sheet-header {
    align-items: flex-start;
    flex-direction: column;
  }

  .sheet-toolbar {
    align-items: flex-start;
    flex-direction: column;
  }

  .history-heading {
    align-items: flex-start;
    flex-direction: column;
  }

  .sheet-tabs {
    width: 100%;
  }

  .request-card {
    align-items: flex-start;
    flex-direction: column;
  }

  .request-actions {
    justify-content: flex-start;
  }
}

@media (max-width: 520px) {
  .availability-card,
  .request-card {
    padding: 18px;
  }

  .sitter-sheet-manager {
    padding: 18px;
  }

  .sitter-sheet-row {
    grid-template-columns: 1fr;
  }

  .sitter-sheet-actions {
    grid-column: auto;
  }

  .availability-card-header {
    gap: 8px;
  }

  .open-interval {
    align-items: flex-start;
    flex-direction: column;
  }

  .time-fields {
    grid-template-columns: 1fr;
    gap: 0;
  }
}
</style>
