<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { authProfile, authRole, refreshProfile } from '@/lib/auth'
import { requireSupabase } from '@/lib/supabase'
import UsPhoneField from '@/components/common/UsPhoneField.vue'
import { formatUsPhone, isValidUsPhone } from '@/lib/usPhone'
import { listPortalLinks, listPortalSections } from '@/services/portalResources'
import type { PortalLink, PortalSection } from '@/types/app'

const sections = ref<PortalSection[]>([])
const links = ref<PortalLink[]>([])
const loading = ref(true)
const savingPhone = ref(false)
const errorMessage = ref('')
const phone = ref('')
const phoneError = ref('')
const phoneNotice = ref('')
const nameDialogOpen = ref(false)
const firstNameDraft = ref('')
const lastNameDraft = ref('')
const displayNameError = ref('')
const savingDisplayName = ref(false)
const roleLabel = computed(() => {
  const labels = {
    master: 'Master',
    raiser: 'Raiser',
    sitter: 'Sitter',
    member: 'Member',
  }
  return authRole.value ? labels[authRole.value] : 'Member'
})
const sitterRoles = ['master', 'raiser', 'sitter']

function linksFor(sectionId: string) {
  return links.value.filter((link) => link.section_id === sectionId)
}

async function loadResources() {
  loading.value = true
  errorMessage.value = ''
  try {
    sections.value = await listPortalSections()
    links.value = await listPortalLinks(sections.value.map((section) => section.id))
  } catch (error) {
    errorMessage.value = error instanceof Error ? error.message : 'Could not load member resources.'
  } finally {
    loading.value = false
  }
}

async function loadPhone() {
  phoneError.value = ''
  try {
    const { data, error } = await requireSupabase().rpc('get_my_profile_phone')
    if (error) throw error
    phone.value = formatUsPhone(data ?? '')
  } catch (error) {
    phoneError.value = error instanceof Error ? error.message : 'Could not load your phone number.'
  }
}

async function savePhone() {
  phoneError.value = ''
  phoneNotice.value = ''
  if (phone.value && !isValidUsPhone(phone.value)) {
    phoneError.value = 'Enter a 10-digit U.S. phone number in the displayed format.'
    return
  }
  savingPhone.value = true
  try {
    const { error } = await requireSupabase().rpc('set_my_profile_phone', {
      p_phone: phone.value.trim(),
    })
    if (error) throw error
    phoneNotice.value = phone.value.trim() ? 'Phone number saved.' : 'Phone number cleared.'
  } catch (error) {
    phoneError.value = error instanceof Error ? error.message : 'Could not save your phone number.'
  } finally {
    savingPhone.value = false
  }
}

function openDisplayNameDialog() {
  const [firstName = '', ...lastNames] = (authProfile.value?.display_name ?? '')
    .trim()
    .split(/\s+/)
  firstNameDraft.value = firstName
  lastNameDraft.value = lastNames.join(' ')
  displayNameError.value = ''
  nameDialogOpen.value = true
}

async function saveDisplayName() {
  const firstName = firstNameDraft.value.trim()
  const lastName = lastNameDraft.value.trim()
  const displayName = [firstName, lastName].filter(Boolean).join(' ')
  displayNameError.value = ''
  if (!firstName) {
    displayNameError.value = 'First name is required.'
    return
  }
  if (displayName.length > 80) {
    displayNameError.value = 'Keep your first and last name to 80 characters or fewer.'
    return
  }
  if (displayName === authProfile.value?.display_name) {
    nameDialogOpen.value = false
    return
  }

  savingDisplayName.value = true
  try {
    const { error } = await requireSupabase().rpc('set_my_profile_display_name', {
      p_first_name: firstName,
      p_last_name: lastName || null,
    })
    if (error) throw error
    await refreshProfile()
    nameDialogOpen.value = false
  } catch (error) {
    displayNameError.value =
      error instanceof Error ? error.message : 'Could not update your displayed name.'
  } finally {
    savingDisplayName.value = false
  }
}

onMounted(() => {
  void loadResources()
  if (authRole.value !== 'master') void loadPhone()
})
</script>

<template>
  <div class="portal-page">
    <v-container class="portal-hero py-12 py-md-16" max-width="1200">
      <div class="hero-copy">
        <p class="eyebrow">Collar Scholars · Member Portal</p>
        <div class="welcome-heading">
          <h1>Welcome{{ authProfile?.display_name ? `, ${authProfile.display_name}` : '' }}</h1>
          <v-btn
            icon="mdi-pencil"
            variant="tonal"
            size="small"
            class="edit-name-button"
            aria-label="Edit your displayed name"
            title="Edit your displayed name"
            @click="openDisplayNameDialog"
          />
        </div>
        <p>Your home for club resources, Canine Companions guidance, and member tools.</p>
        <div class="hero-actions">
          <v-btn
            v-if="sitterRoles.includes(authRole ?? '')"
            class="sitter-sheet-button"
            to="/sitter-signup"
            size="large"
            prepend-icon="mdi-calendar-clock"
          >
            Open Sitter Sheet
          </v-btn>
          <v-btn
            v-if="authRole === 'raiser'"
            :to="{ name: 'dog-feedback' }"
            variant="outlined"
            prepend-icon="mdi-clipboard-text"
          >
            Dogs &amp; sitter feedback
          </v-btn>
        </div>
      </div>
      <div class="member-badge">
        <v-icon icon="mdi-paw" size="22" />
        <span>{{ roleLabel }} access</span>
      </div> 
    </v-container>

    <v-dialog v-model="nameDialogOpen" max-width="460">
      <v-card rounded="xl">
        <form @submit.prevent="saveDisplayName">
          <v-card-title class="pt-6 px-6">Edit your displayed name</v-card-title>
          <v-card-text class="px-6">
            <p class="name-dialog-copy">
              This name appears in the member portal and sitter information.
            </p>
            <v-text-field
              v-model="firstNameDraft"
              label="First name"
              variant="outlined"
              maxlength="80"
              counter="80"
              autofocus
              required
              :error-messages="displayNameError"
              @update:model-value="displayNameError = ''"
            />
            <v-text-field
              v-model="lastNameDraft"
              label="Last name (optional)"
              variant="outlined"
              maxlength="80"
              counter="80"
              @update:model-value="displayNameError = ''"
            />
          </v-card-text>
          <v-card-actions class="px-6 pb-5">
            <v-spacer />
            <v-btn variant="text" :disabled="savingDisplayName" @click="nameDialogOpen = false">
              Cancel
            </v-btn>
            <v-btn type="submit" color="primary" :loading="savingDisplayName">Save name</v-btn>
          </v-card-actions>
        </form>
      </v-card>
    </v-dialog>

    <v-container v-if="authRole === 'master'" class="master-tools-container pb-8" max-width="1200">
      <div class="master-tools-heading">
        <div>
          <p class="eyebrow">Master workspace</p>
          <h2>Management tools</h2>
          <p>Choose an area to manage. These controls are only visible to Master accounts.</p>
        </div>
      </div>

      <div class="master-tools-grid">
        <v-card class="tool-card" variant="flat">
          <div class="tool-card-heading">
            <span class="tool-icon"><v-icon icon="mdi-web" /></span>
            <div>
              <h3>Website content</h3>
              <p>Update public pages and member resources.</p>
            </div>
          </div>
          <div class="tool-actions">
            <v-btn to="/portal/manage-public" variant="outlined" prepend-icon="mdi-web">
              Manage Public Pages
            </v-btn>
            <v-btn to="/portal/manage" variant="outlined" prepend-icon="mdi-pencil">
              Manage Portal Content
            </v-btn>
          </div>
        </v-card>

        <v-card class="tool-card" variant="flat">
          <div class="tool-card-heading">
            <span class="tool-icon"><v-icon icon="mdi-account-group" /></span>
            <div>
              <h3>Member roles</h3>
              <p>Set access for verified club accounts.</p>
            </div>
          </div>
          <div class="tool-actions">
            <v-btn
              :to="{ name: 'officer', query: { tab: 'members' } }"
              variant="outlined"
              prepend-icon="mdi-account-cog"
            >
              Manage member roles
            </v-btn>
          </div>
        </v-card>

        <v-card class="tool-card" variant="flat">
          <div class="tool-card-heading">
            <span class="tool-icon"><v-icon icon="mdi-dog-side" /></span>
            <div>
              <h3>Dogs &amp; Raisers</h3>
              <p>Manage dog assignments and public Raiser cards.</p>
            </div>
          </div>
          <div class="tool-actions">
            <v-btn to="/officer" variant="outlined" prepend-icon="mdi-card-account-details">
              Manage Raiser cards
            </v-btn>
            <v-btn
              :to="{ name: 'officer', query: { tab: 'dogs' } }"
              variant="outlined"
              prepend-icon="mdi-dog-side"
            >
              Manage dogs &amp; Raisers
            </v-btn>
          </div>
        </v-card>

        <v-card class="tool-card" variant="flat">
          <div class="tool-card-heading">
            <span class="tool-icon"><v-icon icon="mdi-clipboard-check-outline" /></span>
            <div>
              <h3>Sitting oversight</h3>
              <p>Review completed sittings and sitter feedback.</p>
            </div>
          </div>
          <div class="tool-actions">
            <v-btn
              :to="{ name: 'dog-feedback' }"
              variant="outlined"
              prepend-icon="mdi-clipboard-text"
            >
              Dogs &amp; sitter feedback
            </v-btn>
          </div>
        </v-card>
      </div>
    </v-container>

    <v-container class="resource-container pb-16" max-width="1200">
      <v-card v-if="authRole !== 'master'" class="contact-card mb-8" variant="flat">
        <div>
          <h2>Contact information</h2>
          <p>
            A phone number is optional. Your email and any number you add are shown to the sitter
            and assigned Raisers only after a sitting is accepted.
          </p>
        </div>
        <form class="contact-form" @submit.prevent="savePhone">
          <UsPhoneField
            v-model="phone"
            label="Phone number (optional)"
            hint="Enter 10 digits. This number is only shared after a sitting is accepted."
          />
          <v-btn type="submit" color="primary" :loading="savingPhone"> Save phone </v-btn>
        </form>
        <v-alert v-if="phoneError" type="error" variant="tonal" density="compact">
          {{ phoneError }}
        </v-alert>
        <v-alert v-if="phoneNotice" type="success" variant="tonal" density="compact">
          {{ phoneNotice }}
        </v-alert>
      </v-card>
      <v-alert v-if="errorMessage" type="error" variant="tonal" class="mb-8">
        {{ errorMessage }}
        <v-btn variant="text" class="ml-2" @click="loadResources">Try again</v-btn>
      </v-alert>
      <div v-if="loading" class="loading-state" role="status">Loading member resources…</div>
      <div v-else-if="sections.length === 0" class="empty-state">
        <v-icon icon="mdi-book-open-page-variant-outline" size="36" />
        <h2>Resources are being prepared</h2>
        <p>Ask a club officer to check the portal content setup.</p>
      </div>

      <div v-else class="resource-grid">
        <v-card
          v-for="section in sections"
          :key="section.id"
          class="resource-card"
          variant="flat"
          :to="{ name: 'portal-resource', params: { slug: section.slug } }"
        >
          <div class="card-icon"><v-icon icon="mdi-book-open-page-variant" /></div>
          <h2>{{ section.title }}</h2>
          <p v-if="section.summary" class="section-summary">{{ section.summary }}</p>
          <div class="resource-card-footer">
            <span>{{ linksFor(section.id).length }} resource links</span>
            <span class="view-resource"
              >View information <v-icon icon="mdi-arrow-right" size="18"
            /></span>
          </div>
        </v-card>
      </div>
    </v-container>
  </div>
</template>

<style scoped>
.portal-page {
  min-height: 65vh;
  background:
    radial-gradient(ellipse at 86% 0%, rgba(244, 201, 93, 0.17), transparent 28rem),
    var(--color-background);
}

.portal-hero {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 24px;
}

.hero-copy {
  max-width: 760px;
}

.eyebrow {
  margin-bottom: 12px;
  color: var(--color-accent);
  font-size: 0.78rem;
  font-weight: 750;
  letter-spacing: 0.12em;
  text-transform: uppercase;
}

h1 {
  color: var(--color-heading);
  font-size: clamp(2.4rem, 6vw, 4rem);
  font-weight: 800;
  letter-spacing: -0.055em;
  line-height: 1.05;
}

.welcome-heading {
  display: flex;
  align-items: center;
  gap: 8px;
}

.welcome-heading h1 {
  min-width: 0;
}

.edit-name-button {
  flex: 0 0 auto;
  color: var(--color-accent);
}

.name-dialog-copy {
  margin-bottom: 18px;
  color: var(--color-muted);
  line-height: 1.5;
}

.contact-card {
  display: grid;
  gap: 16px;
  padding: 24px;
  border: 1px solid var(--color-border);
  border-radius: 20px;
  background: #fff;
}

.contact-card h2 {
  color: var(--color-heading);
  font-size: 1.2rem;
  font-weight: 750;
}

.contact-card p {
  margin-top: 6px;
  color: var(--color-muted);
  line-height: 1.6;
}

.contact-form {
  display: flex;
  align-items: flex-start;
  gap: 12px;
}

.hero-copy > p:not(.eyebrow) {
  margin-top: 16px;
  color: var(--color-muted);
  font-size: 1.12rem;
  line-height: 1.7;
}

.hero-actions {
  display: flex;
  flex-wrap: wrap;
  gap: 16px;
  margin-top: 24px;
}

.master-tools-container {
  margin-bottom: 24px;
  padding: clamp(18px, 2.5vw, 28px) !important;
  border: 1px solid #d9e6f2;
  border-radius: 24px;
  background: linear-gradient(135deg, #edf5fc, #f7fafd);
  box-shadow: 0 12px 30px rgba(16, 47, 82, 0.07);
}

.master-tools-heading {
  margin-bottom: 16px;
}

.master-tools-heading .eyebrow {
  color: var(--color-accent);
}

.master-tools-heading h2 {
  color: var(--color-heading);
  font-size: clamp(1.5rem, 3vw, 2rem);
  font-weight: 750;
  letter-spacing: -0.035em;
}

.master-tools-heading p:not(.eyebrow) {
  margin-top: 6px;
  color: var(--color-muted);
  line-height: 1.6;
}

.master-tools-grid {
  display: grid;
  grid-template-columns: repeat(4, minmax(0, 1fr));
  gap: 12px;
}

.tool-card {
  display: grid;
  align-content: start;
  gap: 16px;
  padding: 18px;
  border: 1px solid #dce7f1;
  border-radius: 16px;
  background: #fff;
  box-shadow: 0 4px 14px rgba(16, 47, 82, 0.035);
  transition:
    transform 150ms ease,
    border-color 150ms ease,
    background-color 150ms ease;
}

.tool-card:hover {
  transform: translateY(-2px);
  border-color: #f2c65d;
  background: #fffefa;
}

.tool-card-heading {
  display: flex;
  align-items: flex-start;
  gap: 10px;
}

.tool-card-heading h3 {
  color: var(--color-heading);
  font-size: 1rem;
  font-weight: 750;
}

.tool-card-heading p {
  margin-top: 3px;
  color: var(--color-muted);
  font-size: 0.84rem;
  line-height: 1.45;
}

.tool-icon {
  display: grid;
  width: 36px;
  height: 36px;
  flex: 0 0 auto;
  place-items: center;
  border-radius: 11px;
  color: var(--color-accent);
  background: var(--color-background-mute);
}

.tool-actions {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
}

.tool-actions :deep(.v-btn) {
  min-height: 38px;
  width: 100%;
  color: var(--color-heading);
  font-size: 0.84rem;
  letter-spacing: 0;
  text-transform: none;
}

.member-badge {
  display: inline-flex;
  flex: 0 0 auto;
  align-items: center;
  gap: 8px;
  padding: 10px 14px;
  border: 1px solid var(--color-border);
  border-radius: 999px;
  color: var(--color-heading);
  background: #fff;
  font-size: 0.9rem;
  font-weight: 700;
}

.sitter-sheet-button {
  color: #fff !important;
  background: var(--color-accent) !important;
}

.sitter-sheet-button:hover {
  background: #104f89 !important;
}

.resource-grid {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: 20px;
}

.resource-card {
  display: flex;
  min-height: 220px;
  flex-direction: column;
  padding: clamp(22px, 3vw, 32px);
  border: 1px solid var(--color-border);
  border-radius: 20px;
  background: #fff;
  box-shadow: var(--color-shadow);
  color: inherit;
  text-decoration: none;
  transition:
    border-color 150ms ease,
    transform 150ms ease;
}

.resource-card:hover {
  transform: translateY(-2px);
  border-color: var(--color-border-hover);
}

.card-icon {
  display: grid;
  width: 42px;
  height: 42px;
  margin-bottom: 18px;
  place-items: center;
  border-radius: 13px;
  color: var(--color-accent);
  background: var(--color-background-mute);
}

.resource-card h2 {
  color: var(--color-heading);
  font-size: 1.35rem;
  font-weight: 750;
  letter-spacing: -0.025em;
  line-height: 1.25;
}

.section-summary {
  margin-top: 10px;
  color: var(--color-muted);
  font-weight: 650;
  line-height: 1.55;
}

.resource-card-footer {
  display: flex;
  justify-content: space-between;
  align-items: center;
  gap: 12px;
  margin-top: auto;
  padding-top: 20px;
  color: var(--color-muted);
  font-size: 0.88rem;
}

.view-resource {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  color: var(--color-accent);
  font-weight: 700;
}

.loading-state,
.empty-state {
  padding: 48px 24px;
  color: var(--color-muted);
  text-align: center;
}

.empty-state h2 {
  margin-top: 12px;
  color: var(--color-heading);
}

.empty-state p {
  margin-top: 6px;
}

@media (max-width: 760px) {
  .portal-hero {
    align-items: flex-start;
    flex-direction: column-reverse;
  }

  .resource-grid {
    grid-template-columns: 1fr;
  }

  .contact-form {
    flex-direction: column;
  }
}

@media (max-width: 1000px) {
  .master-tools-grid {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
}

@media (max-width: 520px) {
  .master-tools-grid {
    grid-template-columns: 1fr;
  }
}
</style>
