<script setup lang="ts">
import { computed, nextTick, onMounted, ref, toRaw } from 'vue'
import {
  deletePublicPageMedia,
  defaultPublicPages,
  getPublicPageMediaUrls,
  loadPublicPageContent,
  savePublicPageContent,
  uploadPublicPageMedia,
} from '@/services/publicPageContent'
import type {
  PublicPageButton,
  PublicPageContent,
  PublicPageSection,
  PublicPageSlug,
  HomePageRole,
} from '@/types/publicPages'

const pageOptions: { title: string; value: PublicPageSlug }[] = [
  { title: 'Home & About Us', value: 'home' },
  { title: 'Get Involved', value: 'involved' },
  { title: 'Events', value: 'events' },
  { title: 'Raisers', value: 'raisers' },
  { title: 'Support', value: 'support' },
]

function clonePageContent(value: PublicPageContent): PublicPageContent {
  return structuredClone(toRaw(value))
}

const pageSlug = ref<PublicPageSlug>('involved')
const content = ref<PublicPageContent>(clonePageContent(defaultPublicPages.involved))
const savedContent = ref<PublicPageContent>(clonePageContent(defaultPublicPages.involved))
const loading = ref(true)
const saving = ref(false)
const uploadingTarget = ref('')
const uploadedMediaUrls = ref<string[]>([])
const pendingMediaDeletion = ref<string[]>([])
const errorMessage = ref('')
const successMessage = ref('')

const pageLabel = computed(
  () => pageOptions.find((option) => option.value === pageSlug.value)?.title ?? 'Public page',
)
const canEditSections = computed(
  () => pageSlug.value === 'involved' || pageSlug.value === 'support',
)
const canEditMainButtons = computed(
  () => pageSlug.value === 'raisers' || pageSlug.value === 'support',
)

function makeId(prefix: string) {
  return `${prefix}-${crypto.randomUUID()}`
}

async function loadPage(nextSlug = pageSlug.value) {
  loading.value = true
  errorMessage.value = ''
  successMessage.value = ''
  content.value = clonePageContent(defaultPublicPages[nextSlug])
  savedContent.value = clonePageContent(content.value)
  try {
    content.value = await loadPublicPageContent(nextSlug)
    savedContent.value = clonePageContent(content.value)
  } catch (error) {
    errorMessage.value =
      error instanceof Error ? error.message : `Could not load ${pageLabel.value} content.`
  } finally {
    loading.value = false
  }
}

function newSection(): PublicPageSection {
  return { id: makeId('section'), title: '', body: '', imageUrl: '', buttons: [] }
}

function newButton(): PublicPageButton {
  return { id: makeId('button'), label: '', url: '' }
}

function newHomeRole(): HomePageRole {
  return { id: makeId('role'), title: '', description: '' }
}

async function addSection() {
  const section = newSection()
  content.value.sections.push(section)
  await nextTick()
  document
    .getElementById(`section-editor-${section.id}`)
    ?.scrollIntoView({ behavior: 'smooth', block: 'start' })
}

function addHomeRole() {
  content.value.home?.aboutRoles.push(newHomeRole())
}

function addButton(buttons: PublicPageButton[]) {
  buttons.push(newButton())
}

function removeButton(buttons: PublicPageButton[], index: number) {
  buttons.splice(index, 1)
}

function isValidLink(value: string) {
  const url = value.trim()
  if (url.startsWith('/') && !url.startsWith('//')) return true
  try {
    return ['http:', 'https:'].includes(new URL(url).protocol)
  } catch {
    return false
  }
}

function validateContent() {
  if (!content.value.title.trim()) {
    errorMessage.value = 'Enter a page title.'
    return false
  }

  if (
    content.value.mainButtons.some((button) => !button.label.trim() || !isValidLink(button.url))
  ) {
    errorMessage.value = 'Every button needs a label and a valid web address or site path.'
    return false
  }

  if (
    content.value.sections.some(
      (section) =>
        !section.title.trim() ||
        section.buttons.some((button) => !button.label.trim() || !isValidLink(button.url)),
    )
  ) {
    errorMessage.value =
      'Every section needs a title, and each button needs a label and valid address.'
    return false
  }

  if (pageSlug.value === 'home') {
    const home = content.value.home
    if (!home?.heroTitle.trim() || !home.aboutTitle.trim()) {
      errorMessage.value = 'Enter a landing-page title and an About Us title.'
      return false
    }
    if (home.heroButtons.some((button) => !button.label.trim() || !isValidLink(button.url))) {
      errorMessage.value = 'Every landing-page button needs a label and valid address.'
      return false
    }
    if (home.aboutRoles.some((role) => !role.title.trim())) {
      errorMessage.value = 'Every About Us role needs a title.'
      return false
    }
  }

  if (pageSlug.value === 'events') {
    try {
      const calendarUrl = new URL(content.value.calendarUrl)
      if (
        calendarUrl.protocol !== 'https:' ||
        calendarUrl.hostname !== 'calendar.google.com' ||
        !calendarUrl.pathname.includes('/calendar/embed')
      ) {
        throw new Error()
      }
    } catch {
      errorMessage.value =
        'Enter the Google Calendar embed address from Calendar settings → Integrate calendar.'
      return false
    }
  }

  return true
}

async function save() {
  errorMessage.value = ''
  successMessage.value = ''
  if (!validateContent()) return

  saving.value = true
  try {
    await savePublicPageContent(pageSlug.value, content.value)
    const retainedUrls = new Set(getPublicPageMediaUrls(content.value))
    const mediaToDelete = [
      ...new Set([
        ...getPublicPageMediaUrls(savedContent.value),
        ...uploadedMediaUrls.value,
        ...pendingMediaDeletion.value,
      ]),
    ].filter((url) => !retainedUrls.has(url))
    savedContent.value = clonePageContent(content.value)
    uploadedMediaUrls.value = []
    pendingMediaDeletion.value = mediaToDelete

    if (mediaToDelete.length) {
      try {
        await deletePublicPageMedia(mediaToDelete)
        pendingMediaDeletion.value = []
        successMessage.value = `${pageLabel.value} page saved. Unreferenced media was cleaned up.`
      } catch (error) {
        errorMessage.value =
          `${pageLabel.value} page saved, but old uploads could not be deleted. Save again to retry cleanup. ${
            error instanceof Error ? error.message : ''
          }`.trim()
      }
    } else {
      successMessage.value = `${pageLabel.value} page saved.`
    }
  } catch (error) {
    errorMessage.value =
      error instanceof Error ? error.message : `Could not save the ${pageLabel.value} page.`
  } finally {
    saving.value = false
  }
}

async function uploadMedia(
  event: Event,
  destination: 'main-image' | 'home-hero' | 'home-about' | PublicPageSection = 'main-image',
) {
  const input = event.target as HTMLInputElement
  const file = input.files?.[0]
  input.value = ''
  if (!file) return

  const target = typeof destination === 'string' ? destination : destination.id
  const homeImage = target === 'home-hero' || target === 'home-about'
  errorMessage.value = ''
  successMessage.value = ''
  uploadingTarget.value = target
  try {
    const url = await uploadPublicPageMedia(file, !homeImage)
    uploadedMediaUrls.value.push(url)
    if (typeof destination !== 'string') {
      destination.imageUrl = url
    } else if (target === 'home-hero') {
      if (content.value.home) content.value.home.heroImageUrl = url
    } else if (target === 'home-about') {
      if (content.value.home) content.value.home.aboutImageUrl = url
    } else {
      content.value.mainImageUrl = url
    }
  } catch (error) {
    errorMessage.value =
      error instanceof Error ? error.message : 'Could not upload this flyer or image.'
  } finally {
    uploadingTarget.value = ''
  }
}

function isPdf(url: string) {
  return /\.pdf(?:$|[?#])/i.test(url)
}

onMounted(() => {
  void loadPage()
})
</script>

<template>
  <v-container class="manage-page py-10 py-md-14" max-width="1100">
    <div class="page-heading">
      <div>
        <p class="eyebrow">Master tools</p>
        <h1>Manage public pages</h1>
        <p>
          Edit page copy, buttons, event calendar, and fundraiser sections. Save changes to replace
          or remove uploaded files.
        </p>
      </div>
      <div class="heading-actions">
        <v-btn variant="text" prepend-icon="mdi-arrow-left" to="/portal">Back to portal</v-btn>
        <v-btn color="primary" prepend-icon="mdi-content-save" :loading="saving" @click="save">
          Save changes
        </v-btn>
      </div>
    </div>

    <v-alert v-if="errorMessage" type="error" variant="tonal" class="my-5">
      {{ errorMessage }}
    </v-alert>
    <v-alert v-if="successMessage" type="success" variant="tonal" class="my-5">
      {{ successMessage }}
    </v-alert>

    <v-card class="editor-card" variant="flat">
      <v-select
        v-model="pageSlug"
        :items="pageOptions"
        item-title="title"
        item-value="value"
        label="Choose a page"
        variant="outlined"
        class="page-select"
        @update:model-value="loadPage"
      />

      <div v-if="loading" class="loading-state">Loading page content…</div>
      <form v-else class="page-form" @submit.prevent="save">
        <h2>{{ pageLabel }} page</h2>
        <template v-if="pageSlug === 'home' && content.home">
          <section class="editor-section">
            <h3>Landing hero</h3>
            <v-text-field
              v-model="content.home.heroTitle"
              label="Main heading"
              required
              variant="outlined"
            />
            <v-textarea
              v-model="content.home.heroSubtitle"
              label="Subtitle"
              rows="2"
              auto-grow
              variant="outlined"
            />
            <div class="media-upload">
              <label>Background image (JPG, PNG, or WebP; up to 8 MB)</label>
              <input
                type="file"
                accept="image/jpeg,image/png,image/webp"
                aria-label="Upload landing hero background image"
                @change="uploadMedia($event, 'home-hero')"
              />
              <span v-if="uploadingTarget === 'home-hero'" class="upload-status">Uploading…</span>
              <v-img
                v-if="content.home.heroImageUrl"
                :src="content.home.heroImageUrl"
                alt="Landing hero background preview"
                height="200"
                cover
                class="home-image-preview rounded-lg"
              />
              <v-btn
                v-if="content.home.heroImageUrl"
                type="button"
                variant="text"
                color="error"
                @click="content.home.heroImageUrl = ''"
              >
                Restore default image
              </v-btn>
            </div>
            <div class="section-heading">
              <div>
                <h4>Landing buttons</h4>
                <p>Edit the button labels and destinations shown over the hero image.</p>
              </div>
              <v-btn
                type="button"
                size="small"
                prepend-icon="mdi-plus"
                @click="addButton(content.home.heroButtons)"
              >
                Add button
              </v-btn>
            </div>
            <div
              v-for="(button, index) in content.home.heroButtons"
              :key="button.id"
              class="button-editor"
            >
              <v-text-field v-model="button.label" label="Button text" variant="outlined" />
              <v-text-field
                v-model="button.url"
                label="Button link"
                placeholder="https://example.com or /involved"
                variant="outlined"
              />
              <v-btn
                type="button"
                icon="mdi-delete-outline"
                variant="text"
                color="error"
                :aria-label="`Remove landing button ${index + 1}`"
                @click="removeButton(content.home.heroButtons, index)"
              />
            </div>
          </section>

          <section class="editor-section">
            <h3>About Us</h3>
            <v-text-field
              v-model="content.home.aboutTitle"
              label="Section heading"
              required
              variant="outlined"
            />
            <v-textarea
              v-model="content.home.aboutIntro"
              label="Introduction"
              rows="3"
              auto-grow
              variant="outlined"
            />
            <div class="media-upload">
              <label>About photo (JPG, PNG, or WebP; up to 8 MB)</label>
              <input
                type="file"
                accept="image/jpeg,image/png,image/webp"
                aria-label="Upload About Us photo"
                @change="uploadMedia($event, 'home-about')"
              />
              <span v-if="uploadingTarget === 'home-about'" class="upload-status">Uploading…</span>
              <v-img
                v-if="content.home.aboutImageUrl"
                :src="content.home.aboutImageUrl"
                alt="About Us photo preview"
                height="200"
                cover
                class="home-image-preview rounded-lg"
              />
              <v-btn
                v-if="content.home.aboutImageUrl"
                type="button"
                variant="text"
                color="error"
                @click="content.home.aboutImageUrl = ''"
              >
                Restore default photo
              </v-btn>
            </div>
            <v-text-field
              v-model="content.home.aboutPhotoCaption"
              label="Photo caption"
              variant="outlined"
            />
            <v-text-field
              v-model="content.home.aboutSubheading"
              label="Ways to take part heading"
              variant="outlined"
            />
            <div class="section-heading">
              <div>
                <h4>Member roles</h4>
                <p>Update the short descriptions, or add and remove roles.</p>
              </div>
              <v-btn type="button" size="small" prepend-icon="mdi-plus" @click="addHomeRole">
                Add role
              </v-btn>
            </div>
            <div
              v-for="(role, index) in content.home.aboutRoles"
              :key="role.id"
              class="role-editor"
            >
              <v-text-field v-model="role.title" label="Role title" variant="outlined" />
              <v-textarea
                v-model="role.description"
                label="Role description"
                rows="2"
                auto-grow
                variant="outlined"
              />
              <v-btn
                type="button"
                icon="mdi-delete-outline"
                variant="text"
                color="error"
                :aria-label="`Remove role ${index + 1}`"
                @click="content.home.aboutRoles.splice(index, 1)"
              />
            </div>
            <v-textarea
              v-model="content.home.aboutClosing"
              label="Closing text"
              rows="2"
              auto-grow
              variant="outlined"
            />
          </section>
        </template>
        <template v-else>
          <v-text-field v-model="content.eyebrow" label="Small heading" variant="outlined" />
          <v-text-field v-model="content.title" label="Page title" required variant="outlined" />
          <v-textarea
            v-model="content.description"
            label="Page introduction"
            rows="3"
            auto-grow
            variant="outlined"
          />
        </template>

        <section v-if="pageSlug === 'events'" class="editor-section">
          <h3>Google Calendar</h3>
          <v-text-field
            v-model="content.calendarUrl"
            label="Google Calendar embed URL"
            type="url"
            placeholder="https://calendar.google.com/calendar/embed?..."
            hint="Copy the embed URL from Google Calendar → Settings → Integrate calendar."
            persistent-hint
            required
            variant="outlined"
          />
        </section>

        <section v-if="pageSlug === 'support'" class="editor-section">
          <h3>Main page image</h3>
          <p>Upload an image or PDF flyer (JPG, PNG, WebP, or PDF; up to 8 MB).</p>
          <input
            type="file"
            accept="image/jpeg,image/png,image/webp,application/pdf"
            aria-label="Upload support page image or flyer"
            @change="uploadMedia($event)"
          />
          <span v-if="uploadingTarget === 'main-image'" class="upload-status">Uploading…</span>
          <div v-if="content.mainImageUrl" class="media-preview">
            <iframe
              v-if="isPdf(content.mainImageUrl)"
              :src="content.mainImageUrl"
              title="Support page PDF preview"
            />
            <v-img
              v-else
              :src="content.mainImageUrl"
              alt="Support page image"
              max-height="280"
              contain
            />
            <v-btn type="button" variant="text" color="error" @click="content.mainImageUrl = ''">
              Remove image
            </v-btn>
          </div>
        </section>

        <section v-if="canEditMainButtons" class="editor-section">
          <div class="section-heading">
            <div>
              <h3>Main buttons</h3>
              <p>These appear beside the main page introduction.</p>
            </div>
            <v-btn
              type="button"
              size="small"
              prepend-icon="mdi-plus"
              @click="addButton(content.mainButtons)"
            >
              Add button
            </v-btn>
          </div>
          <div
            v-for="(button, index) in content.mainButtons"
            :key="button.id"
            class="button-editor"
          >
            <v-text-field v-model="button.label" label="Button text" variant="outlined" />
            <v-text-field
              v-model="button.url"
              label="Button link"
              placeholder="https://example.com or /support"
              variant="outlined"
            />
            <v-btn
              icon="mdi-delete-outline"
              variant="text"
              color="error"
              :aria-label="`Remove button ${index + 1}`"
              @click="removeButton(content.mainButtons, index)"
            />
          </div>
        </section>

        <section v-if="canEditSections" class="editor-section">
          <div class="section-heading">
            <div>
              <h3>
                {{ pageSlug === 'involved' ? 'Ways to get involved' : 'Additional sections' }}
              </h3>
              <p>
                {{
                  pageSlug === 'involved'
                    ? 'Each section appears as a card. Add a card for another way to help.'
                    : 'Add fundraiser details, a flyer, and one or more buttons.'
                }}
              </p>
            </div>
            <v-btn type="button" size="small" prepend-icon="mdi-plus" @click="addSection">
              Add section
            </v-btn>
          </div>

          <v-card
            v-for="(section, index) in content.sections"
            :key="section.id"
            :id="`section-editor-${section.id}`"
            class="section-editor"
            variant="flat"
          >
            <div class="section-editor-heading">
              <h4>Section {{ index + 1 }}</h4>
              <v-btn
                icon="mdi-delete-outline"
                type="button"
                variant="text"
                color="error"
                :aria-label="`Remove section ${index + 1}`"
                @click="content.sections.splice(index, 1)"
              />
            </div>
            <v-text-field
              v-model="section.title"
              label="Section title"
              required
              variant="outlined"
            />
            <v-textarea v-model="section.body" label="Text" rows="3" auto-grow variant="outlined" />
            <div v-if="pageSlug === 'support'" class="media-upload">
              <label>Flyer or image (JPG, PNG, WebP, or PDF; up to 8 MB)</label>
              <input
                type="file"
                accept="image/jpeg,image/png,image/webp,application/pdf"
                :aria-label="`Upload image or flyer for section ${index + 1}`"
                @change="uploadMedia($event, section)"
              />
              <span v-if="uploadingTarget === section.id" class="upload-status">Uploading…</span>
              <div v-if="section.imageUrl" class="media-preview">
                <iframe
                  v-if="isPdf(section.imageUrl)"
                  :src="section.imageUrl"
                  :title="`${section.title} PDF preview`"
                />
                <v-img
                  v-else
                  :src="section.imageUrl"
                  :alt="`${section.title} flyer`"
                  max-height="280"
                  contain
                />
                <v-btn type="button" variant="text" color="error" @click="section.imageUrl = ''">
                  Remove image
                </v-btn>
              </div>
            </div>

            <div class="section-heading button-heading">
              <h4>Buttons</h4>
              <v-btn
                type="button"
                size="small"
                variant="text"
                prepend-icon="mdi-plus"
                @click="addButton(section.buttons)"
              >
                Add button
              </v-btn>
            </div>
            <div
              v-for="(button, buttonIndex) in section.buttons"
              :key="button.id"
              class="button-editor"
            >
              <v-text-field v-model="button.label" label="Button text" variant="outlined" />
              <v-text-field
                v-model="button.url"
                label="Button link"
                placeholder="https://example.com or /support"
                variant="outlined"
              />
              <v-btn
                icon="mdi-delete-outline"
                type="button"
                variant="text"
                color="error"
                :aria-label="`Remove button ${buttonIndex + 1}`"
                @click="removeButton(section.buttons, buttonIndex)"
              />
            </div>
          </v-card>
        </section>

        <div class="form-actions">
          <v-btn type="submit" color="primary" :loading="saving">Save {{ pageLabel }}</v-btn>
        </div>
      </form>
    </v-card>
  </v-container>
</template>

<style scoped>
.manage-page {
  min-height: 65vh;
}

.page-heading,
.heading-actions,
.section-heading,
.section-editor-heading,
.form-actions {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 14px;
}

.page-heading {
  margin-bottom: 28px;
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
h2,
h3,
h4 {
  color: var(--color-heading);
  font-weight: 750;
  letter-spacing: -0.035em;
}

h1 {
  font-size: clamp(2rem, 5vw, 3rem);
}

.page-heading p:not(.eyebrow),
.section-heading p,
.editor-section > p {
  margin-top: 8px;
  color: var(--color-muted);
}

.editor-card {
  padding: clamp(18px, 3vw, 30px);
  border: 1px solid var(--color-border);
  border-radius: 18px;
  background: #fff;
  box-shadow: var(--color-shadow);
}

.page-select {
  max-width: 420px;
}

.page-form {
  display: grid;
  gap: 8px;
}

.editor-section {
  display: grid;
  gap: 14px;
  margin-top: 12px;
  padding-top: 22px;
  border-top: 1px solid var(--color-border);
}

.section-heading {
  margin-bottom: 4px;
}

.section-editor {
  display: grid;
  gap: 10px;
  padding: 18px;
  border: 1px solid var(--color-border);
  border-radius: 14px;
  scroll-margin-top: 96px;
}

.section-editor-heading {
  margin-bottom: 4px;
}

.button-editor {
  display: grid;
  grid-template-columns: minmax(140px, 0.75fr) minmax(200px, 1.4fr) 44px;
  align-items: start;
  gap: 8px;
}

.button-editor :deep(.v-input) {
  min-width: 0;
}

.role-editor {
  display: grid;
  grid-template-columns: minmax(140px, 0.75fr) minmax(200px, 1.4fr) 44px;
  align-items: start;
  gap: 8px;
}

.role-editor :deep(.v-input) {
  min-width: 0;
}

.button-heading {
  margin-top: 6px;
}

.media-upload {
  display: grid;
  gap: 10px;
}

.media-upload label {
  color: var(--color-heading);
  font-weight: 650;
}

.media-preview {
  display: grid;
  justify-items: start;
  gap: 8px;
  padding: 12px;
  border: 1px solid var(--color-border);
  border-radius: 12px;
}

.media-preview iframe {
  width: min(100%, 700px);
  height: 420px;
  border: 0;
}

.media-preview :deep(.v-img) {
  width: min(100%, 700px);
}

.upload-status,
.loading-state {
  color: var(--color-muted);
}

.loading-state {
  padding: 36px;
  text-align: center;
}

.form-actions {
  justify-content: flex-start;
  margin-top: 18px;
}

@media (max-width: 720px) {
  .page-heading,
  .heading-actions {
    align-items: flex-start;
    flex-direction: column;
  }

  .button-editor {
    grid-template-columns: minmax(0, 1fr) 44px;
  }

  .button-editor > :nth-child(2) {
    grid-column: 1;
  }

  .button-editor > :nth-child(3) {
    grid-column: 2;
    grid-row: 1;
  }

  .role-editor {
    grid-template-columns: minmax(0, 1fr) 44px;
  }

  .role-editor > :nth-child(2) {
    grid-column: 1;
  }

  .role-editor > :nth-child(3) {
    grid-column: 2;
    grid-row: 1;
  }
}
</style>
