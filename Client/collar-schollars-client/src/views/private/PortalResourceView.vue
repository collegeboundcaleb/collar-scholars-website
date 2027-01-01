<script setup lang="ts">
import { computed, ref, watch } from "vue";
import { safeHttpUrl } from "@/lib/safeUrls";
import { useRoute } from "vue-router";
import { listPortalLinks, listPortalSections } from "@/services/portalResources";
import type { PortalLink, PortalSection } from "@/types/app";

const route = useRoute();
const section = ref<PortalSection | null>(null);
const links = ref<PortalLink[]>([]);
const loading = ref(true);
const errorMessage = ref("");
const slug = computed(() => (typeof route.params.slug === "string" ? route.params.slug : ""));
const safeLinks = computed(() =>
  links.value.flatMap((link) => {
    const url = safeHttpUrl(link.url);
    return url ? [{ ...link, url }] : [];
  }),
);

async function loadResource() {
  loading.value = true;
  errorMessage.value = "";
  section.value = null;
  links.value = [];

  try {
    const sections = await listPortalSections();
    section.value = sections.find((item) => item.slug === slug.value) ?? null;
    if (section.value) {
      links.value = await listPortalLinks([section.value.id]);
    }
  } catch (error) {
    errorMessage.value =
      error instanceof Error ? error.message : "Could not load this member resource.";
  } finally {
    loading.value = false;
  }
}

watch(slug, () => void loadResource(), { immediate: true });
</script>

<template>
  <div class="resource-page">
    <v-container class="resource-container py-10 py-md-14" max-width="1000">
      <v-btn class="back-link mb-8" variant="text" prepend-icon="mdi-arrow-left" to="/portal">
        All member resources
      </v-btn>

      <div v-if="loading" class="loading-state" role="status">Loading member resource…</div>
      <v-alert v-else-if="errorMessage" type="error" variant="tonal">
        {{ errorMessage }}
        <v-btn variant="text" class="ml-2" @click="loadResource">Try again</v-btn>
      </v-alert>
      <v-card v-else-if="!section" class="empty-state" variant="flat">
        <v-icon icon="mdi-book-open-page-variant-outline" size="36" />
        <h1>Resource not found</h1>
        <p>This resource may have been removed or may not be available for your role.</p>
        <v-btn color="primary" to="/portal">Return to member portal</v-btn>
      </v-card>
      <article v-else class="resource-content">
        <p class="eyebrow">Member resource</p>
        <h1>{{ section.title }}</h1>
        <p v-if="section.summary" class="section-summary">{{ section.summary }}</p>
        <p v-if="section.body" class="section-body">{{ section.body }}</p>

        <section
          v-if="safeLinks.length"
          class="resource-links"
          aria-labelledby="resource-links-heading"
        >
          <h2 id="resource-links-heading">Helpful links</h2>
          <a
            v-for="link in safeLinks"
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
        </section>
      </article>
    </v-container>
  </div>
</template>

<style scoped>
.resource-page {
  min-height: 65vh;
  background:
    radial-gradient(ellipse at 86% 0%, rgba(244, 201, 93, 0.17), transparent 28rem),
    var(--color-background);
}

.back-link {
  color: var(--color-accent);
  font-weight: 650;
}

.resource-content,
.empty-state {
  padding: clamp(24px, 5vw, 48px);
  border: 1px solid var(--color-border);
  border-radius: 20px;
  background: #fff;
  box-shadow: var(--color-shadow);
}

.eyebrow {
  margin-bottom: 10px;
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
  font-size: clamp(2rem, 5vw, 3.25rem);
  line-height: 1.12;
}

.section-summary {
  margin-top: 16px;
  color: var(--color-muted);
  font-size: 1.08rem;
  font-weight: 650;
  line-height: 1.6;
}

.section-body {
  margin-top: 24px;
  color: var(--color-text);
  line-height: 1.8;
  white-space: pre-line;
}

.resource-links {
  display: grid;
  gap: 10px;
  margin-top: 32px;
}

.resource-links h2 {
  margin-bottom: 4px;
  font-size: 1.3rem;
}

.resource-link {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 16px;
  padding: 14px 16px;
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
  gap: 4px;
}

.link-copy strong {
  color: var(--color-accent);
}

.link-copy small {
  color: var(--color-muted);
  font-size: 0.86rem;
  line-height: 1.5;
}

.loading-state,
.empty-state {
  color: var(--color-muted);
  text-align: center;
}

.loading-state {
  padding: 48px 24px;
}

.empty-state {
  display: grid;
  justify-items: center;
  gap: 14px;
}

.empty-state h1 {
  font-size: clamp(1.7rem, 4vw, 2.4rem);
}

.empty-state p {
  margin-bottom: 4px;
  line-height: 1.6;
}
</style>
