<script setup lang="ts">
import { computed, onMounted, ref, watch } from "vue";
import { authProfile, authRole, refreshProfile } from "@/lib/auth";
import { requireSupabase } from "@/lib/supabase";
import { listPortalLinks, listPortalSections } from "@/services/portalResources";
import type { PortalLink, PortalSection } from "@/types/app";
import UsPhoneField from "@/components/common/UsPhoneField.vue";
import { isValidUsPhone } from "@/lib/usPhone";

const sections = ref<PortalSection[]>([]);
const links = ref<PortalLink[]>([]);
const loading = ref(true);
const savingPhone = ref(false);
const errorMessage = ref("");
const phoneError = ref("");
const phoneNotice = ref("");
const phone = ref(authProfile.value?.phone ?? "");
const roleLabel = computed(() => {
  const labels = {
    master: "Master",
    raiser: "Raiser",
    sitter: "Sitter",
    member: "Member",
  };
  return authRole.value ? labels[authRole.value] : "Member";
});
const sitterRoles = ["master", "raiser", "sitter"];

watch(authProfile, (profile) => {
  phone.value = profile?.phone ?? "";
});

function linksFor(sectionId: string) {
  return links.value.filter((link) => link.section_id === sectionId);
}

async function savePhone() {
  phoneError.value = "";
  phoneNotice.value = "";
  if (!isValidUsPhone(phone.value)) {
    phoneError.value = "Enter a 10-digit U.S. phone number in the displayed format.";
    return;
  }

  savingPhone.value = true;
  try {
    const { error } = await requireSupabase().rpc("set_profile_phone", {
      p_phone: phone.value.trim(),
    });
    if (error) throw error;
    await refreshProfile();
    phoneNotice.value = "Phone number saved.";
  } catch (error) {
    phoneError.value = error instanceof Error ? error.message : "Could not save your phone number.";
  } finally {
    savingPhone.value = false;
  }
}

async function loadResources() {
  loading.value = true;
  errorMessage.value = "";
  try {
    sections.value = await listPortalSections();
    links.value = await listPortalLinks(sections.value.map((section) => section.id));
  } catch (error) {
    errorMessage.value =
      error instanceof Error ? error.message : "Could not load member resources.";
  } finally {
    loading.value = false;
  }
}

onMounted(() => {
  void loadResources();
});
</script>

<template>
  <div class="portal-page">
    <v-container class="portal-hero py-12 py-md-16" max-width="1200">
      <div class="hero-copy">
        <p class="eyebrow">Collar Scholars · Member Portal</p>
        <h1>Welcome{{ authProfile?.display_name ? `, ${authProfile.display_name}` : "" }}</h1>
        <p>
          Your home for club resources, Canine Companions guidance, and member tools.
        </p>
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
            v-if="authRole === 'master'"
            to="/portal/manage"
            variant="outlined"
            size="large"
            prepend-icon="mdi-pencil"
          >
            Manage Portal Content
          </v-btn>
          <v-btn
            v-if="authRole === 'master'"
            to="/officer"
            color="secondary"
            size="large"
            prepend-icon="mdi-dog"
          >
            Create or edit raiser cards
          </v-btn>
          <v-btn
            v-if="authRole === 'master'"
            :to="{ name: 'officer', query: { tab: 'members' } }"
            variant="text"
            prepend-icon="mdi-account-group"
          >
            Manage member roles
          </v-btn>
          <v-btn
            v-if="authRole === 'master'"
            :to="{ name: 'officer', query: { tab: 'dogs' } }"
            variant="text"
            prepend-icon="mdi-dog-side"
          >
            Manage dogs &amp; Raisers
          </v-btn>
          <v-btn
            v-if="authRole === 'master' || authRole === 'raiser'"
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

    <v-container class="resource-container pb-16" max-width="1200">
      <v-card class="contact-card mb-8" variant="flat">
        <div>
          <h2>Contact information</h2>
          <p>
            Add a phone number before requesting or accepting a sitting. Your number is shared
            with the people involved in that request by email.
          </p>
        </div>
        <form class="contact-form" @submit.prevent="savePhone">
          <UsPhoneField
            v-model="phone"
            :hide-details="phoneError ? false : 'auto'"
            hint="Your phone number is shared with the people involved in sitting requests."
          />
          <v-btn type="submit" color="primary" :loading="savingPhone">
            Save phone
          </v-btn>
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
        >
          <div class="card-icon"><v-icon icon="mdi-book-open-page-variant" /></div>
          <h2>{{ section.title }}</h2>
          <p v-if="section.summary" class="section-summary">{{ section.summary }}</p>
          <p v-if="section.body" class="section-body">{{ section.body }}</p>
          <div v-if="linksFor(section.id).length" class="resource-links">
            <a
              v-for="link in linksFor(section.id)"
              :key="link.id"
              :href="link.url"
              target="_blank"
              rel="noopener noreferrer"
              class="resource-link"
            >
              <span class="link-copy">
                <strong>{{ link.title }}</strong>
                <small v-if="link.description">{{ link.description }}</small>
              </span>
              <v-icon icon="mdi-open-in-new" size="18" />
            </a>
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
  align-items: flex-end;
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

.hero-copy > p:not(.eyebrow) {
  margin-top: 16px;
  color: var(--color-muted);
  font-size: 1.12rem;
  line-height: 1.7;
}

.hero-actions {
  display: flex;
  flex-wrap: wrap;
  gap: 12px;
  margin-top: 24px;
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

.resource-grid {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: 20px;
}

.resource-card {
  padding: clamp(22px, 3vw, 32px);
  border: 1px solid var(--color-border);
  border-radius: 20px;
  background: #fff;
  box-shadow: var(--color-shadow);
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
  color: var(--color-accent-2);
  font-weight: 650;
  line-height: 1.55;
}

.section-body {
  margin-top: 12px;
  color: var(--color-text);
  line-height: 1.7;
  white-space: pre-line;
}

.resource-links {
  display: grid;
  gap: 8px;
  margin-top: 20px;
}

.resource-link {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 16px;
  padding: 12px 14px;
  border: 1px solid var(--color-border);
  border-radius: 12px;
  color: var(--color-heading);
  background: var(--color-background-soft);
  text-decoration: none;
  transition:
    border-color 150ms ease,
    background 150ms ease,
    transform 150ms ease;
}

.resource-link:hover {
  transform: translateY(-1px);
  border-color: var(--color-border-hover);
  background: var(--color-background-mute);
}

.link-copy {
  display: grid;
  gap: 3px;
}

.link-copy strong {
  color: var(--color-accent);
  font-size: 0.95rem;
}

.link-copy small {
  color: var(--color-muted);
  font-size: 0.82rem;
  line-height: 1.45;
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

  .contact-form {
    flex-direction: column;
  }

  .resource-grid {
    grid-template-columns: 1fr;
  }
}
</style>
