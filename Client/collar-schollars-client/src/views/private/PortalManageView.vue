<script setup lang="ts">
import { computed, onMounted, reactive, ref } from "vue";
import {
  deletePortalLink,
  deletePortalSection,
  listPortalLinks,
  listPortalSections,
  savePortalLink,
  savePortalSection,
} from "@/services/portalResources";
import type { PortalLink, PortalSection } from "@/types/app";
import type { AppRole } from "@/types/app";

const sections = ref<PortalSection[]>([]);
const links = ref<PortalLink[]>([]);
const selectedId = ref("");
const loading = ref(true);
const saving = ref(false);
const errorMessage = ref("");
const successMessage = ref("");
const linkDialog = ref(false);
const editingLinkId = ref("");

const emptySection = () => ({
  slug: "",
  title: "",
  summary: "",
  body: "",
  visibility_roles: ["master", "raiser", "sitter", "member"] as AppRole[],
  sort_order: 10,
  published: true,
});
const sectionForm = reactive(emptySection());
const linkForm = reactive({
  title: "",
  url: "",
  description: "",
  sort_order: 10,
});
const roleOptions: { title: string; value: AppRole }[] = [
  { title: "Master", value: "master" },
  { title: "Raiser", value: "raiser" },
  { title: "Sitter", value: "sitter" },
  { title: "General Member", value: "member" },
];

const selectedSection = computed(
  () => sections.value.find((section) => section.id === selectedId.value) ?? null,
);
const selectedLinks = computed(() =>
  links.value.filter((link) => link.section_id === selectedId.value),
);

function showError(error: unknown, fallback: string) {
  errorMessage.value = error instanceof Error ? error.message : fallback;
}

async function load() {
  loading.value = true;
  errorMessage.value = "";
  try {
    sections.value = await listPortalSections();
    links.value = await listPortalLinks(sections.value.map((section) => section.id));
    if (selectedId.value && !sections.value.some((section) => section.id === selectedId.value)) {
      selectedId.value = "";
    }
  } catch (error) {
    showError(error, "Could not load portal content.");
  } finally {
    loading.value = false;
  }
}

function editSection(section: PortalSection) {
  selectedId.value = section.id;
  Object.assign(sectionForm, {
    slug: section.slug,
    title: section.title,
    summary: section.summary,
    body: section.body,
    visibility_roles: [...section.visibility_roles],
    sort_order: section.sort_order,
    published: section.published,
  });
  errorMessage.value = "";
  successMessage.value = "";
}

function newSection() {
  selectedId.value = "";
  Object.assign(sectionForm, emptySection());
  errorMessage.value = "";
  successMessage.value = "";
}

function slugFromTitle(title: string) {
  return title
    .trim()
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/^-|-$/g, "");
}

async function saveSection() {
  errorMessage.value = "";
  successMessage.value = "";
  if (!sectionForm.visibility_roles.length) {
    errorMessage.value = "Choose at least one role that can view this section.";
    return;
  }

  const slug = (sectionForm.slug || slugFromTitle(sectionForm.title)).trim();
  saving.value = true;
  try {
    await savePortalSection({
      ...(selectedId.value ? { id: selectedId.value } : {}),
      ...sectionForm,
      slug,
      title: sectionForm.title.trim(),
    });
    successMessage.value = "Section saved.";
    await load();
    const savedSection = sections.value.find((section) => section.slug === slug);
    if (savedSection) editSection(savedSection);
  } catch (error) {
    showError(error, "Could not save this section.");
  } finally {
    saving.value = false;
  }
}

async function removeSection() {
  if (!selectedSection.value) return;
  const confirmed = window.confirm(
    `Delete "${selectedSection.value.title}" and all of its resource links?`,
  );
  if (!confirmed) return;

  errorMessage.value = "";
  try {
    await deletePortalSection(selectedSection.value.id);
    selectedId.value = "";
    Object.assign(sectionForm, emptySection());
    successMessage.value = "Section deleted.";
    await load();
  } catch (error) {
    showError(error, "Could not delete this section.");
  }
}

function openNewLink() {
  editingLinkId.value = "";
  Object.assign(linkForm, {
    title: "",
    url: "",
    description: "",
    sort_order: (selectedLinks.value.length + 1) * 10,
  });
  linkDialog.value = true;
}

function editLink(link: PortalLink) {
  editingLinkId.value = link.id;
  Object.assign(linkForm, {
    title: link.title,
    url: link.url,
    description: link.description,
    sort_order: link.sort_order,
  });
  linkDialog.value = true;
}

async function saveLink() {
  if (!selectedSection.value) return;
  errorMessage.value = "";

  try {
    const parsedUrl = new URL(linkForm.url);
    if (!["http:", "https:"].includes(parsedUrl.protocol)) {
      throw new Error("Links must use a secure HTTPS or HTTP address.");
    }
    await savePortalLink({
      ...(editingLinkId.value ? { id: editingLinkId.value } : {}),
      section_id: selectedSection.value.id,
      title: linkForm.title.trim(),
      url: linkForm.url.trim(),
      description: linkForm.description.trim(),
      sort_order: Number(linkForm.sort_order),
    });
    linkDialog.value = false;
    successMessage.value = "Resource link saved.";
    await load();
  } catch (error) {
    showError(error, "Could not save this link. Check that the address is valid.");
  }
}

async function removeLink(link: PortalLink) {
  if (!window.confirm(`Delete the "${link.title}" link?`)) return;
  errorMessage.value = "";
  try {
    await deletePortalLink(link.id);
    successMessage.value = "Resource link deleted.";
    await load();
  } catch (error) {
    showError(error, "Could not delete this link.");
  }
}

onMounted(() => {
  void load();
});
</script>

<template>
  <v-container class="manage-page py-10 py-md-14" max-width="1280">
    <div class="page-heading">
      <div>
        <p class="eyebrow">Master tools</p>
        <h1>Manage portal resources</h1>
        <p>Edit the information and links members see in the portal.</p>
      </div>
      <div class="heading-actions">
        <v-btn variant="text" prepend-icon="mdi-arrow-left" to="/portal">Back to portal</v-btn>
        <v-btn color="primary" prepend-icon="mdi-plus" @click="newSection">New section</v-btn>
      </div>
    </div>

    <v-alert v-if="errorMessage" type="error" variant="tonal" class="my-5">
      {{ errorMessage }}
    </v-alert>
    <v-alert v-if="successMessage" type="success" variant="tonal" class="my-5">
      {{ successMessage }}
    </v-alert>

    <div v-if="loading" class="loading-state">Loading portal content…</div>
    <div v-else class="editor-layout">
      <v-card class="section-list" variant="flat">
        <h2>Sections</h2>
        <p class="list-hint">Select a section to edit its text, visibility, and links.</p>
        <button
          v-for="section in sections"
          :key="section.id"
          type="button"
          class="section-choice"
          :class="{ selected: selectedId === section.id }"
          @click="editSection(section)"
        >
          <strong>{{ section.title }}</strong>
          <small>{{ section.published ? "Published" : "Draft" }} · {{ section.slug }}</small>
        </button>
        <p v-if="sections.length === 0" class="list-hint">No sections yet.</p>
      </v-card>

      <v-card class="editor-card" variant="flat">
        <form class="section-form" @submit.prevent="saveSection">
          <h2>{{ selectedId ? "Edit section" : "Create a section" }}</h2>
          <v-text-field
            v-model="sectionForm.title"
            label="Section title"
            required
            variant="outlined"
          />
          <v-text-field
            v-model="sectionForm.slug"
            label="URL-safe key (leave blank to generate from title)"
            hint="Use lowercase letters, numbers, and hyphens."
            persistent-hint
            variant="outlined"
          />
          <v-text-field
            v-model="sectionForm.summary"
            label="Short description"
            variant="outlined"
          />
          <v-textarea
            v-model="sectionForm.body"
            label="Resource information"
            hint="Plain text; blank lines become paragraph breaks."
            persistent-hint
            rows="8"
            auto-grow
            variant="outlined"
          />
          <v-select
            v-model="sectionForm.visibility_roles"
            :items="roleOptions"
            label="Visible to roles"
            multiple
            chips
            closable-chips
            variant="outlined"
          />
          <div class="form-footer">
            <v-text-field
              v-model.number="sectionForm.sort_order"
              label="Display order"
              type="number"
              min="0"
              variant="outlined"
            />
            <v-switch
              v-model="sectionForm.published"
              label="Published"
              color="primary"
              hide-details
            />
          </div>
          <div class="form-actions">
            <v-btn color="primary" type="submit" :loading="saving">Save section</v-btn>
            <v-btn v-if="selectedId" color="error" variant="text" @click="removeSection">
              Delete section
            </v-btn>
          </div>
        </form>

        <v-divider v-if="selectedId" class="my-8" />
        <section v-if="selectedId" class="links-editor">
          <div class="links-heading">
            <div>
              <h2>Resource links</h2>
              <p>These links appear in this section.</p>
            </div>
            <v-btn size="small" prepend-icon="mdi-plus" @click="openNewLink">Add link</v-btn>
          </div>
          <div v-if="selectedLinks.length" class="link-list">
            <div v-for="link in selectedLinks" :key="link.id" class="link-row">
              <div>
                <strong>{{ link.title }}</strong>
                <small>{{ link.url }}</small>
                <small v-if="link.description">{{ link.description }}</small>
              </div>
              <div class="row-actions">
                <v-btn icon="mdi-pencil" size="small" variant="text" :aria-label="`Edit ${link.title}`" @click="editLink(link)" />
                <v-btn icon="mdi-delete-outline" size="small" variant="text" color="error" :aria-label="`Delete ${link.title}`" @click="removeLink(link)" />
              </div>
            </div>
          </div>
          <p v-else class="list-hint">No links in this section yet.</p>
        </section>
      </v-card>
    </div>

    <v-dialog v-model="linkDialog" max-width="560">
      <v-card class="link-dialog pa-6">
        <h2>{{ editingLinkId ? "Edit resource link" : "Add a resource link" }}</h2>
        <form class="link-form mt-5" @submit.prevent="saveLink">
          <v-text-field v-model="linkForm.title" label="Link title" required variant="outlined" />
          <v-text-field
            v-model="linkForm.url"
            label="Web address"
            type="url"
            placeholder="https://example.com"
            required
            variant="outlined"
          />
          <v-text-field v-model="linkForm.description" label="Short note" variant="outlined" />
          <v-text-field
            v-model.number="linkForm.sort_order"
            label="Display order"
            type="number"
            min="0"
            variant="outlined"
          />
          <div class="form-actions">
            <v-btn type="button" variant="text" @click="linkDialog = false">Cancel</v-btn>
            <v-btn type="submit" color="primary">Save link</v-btn>
          </div>
        </form>
      </v-card>
    </v-dialog>
  </v-container>
</template>

<style scoped>
.manage-page {
  min-height: 65vh;
}

.page-heading,
.heading-actions,
.form-footer,
.form-actions,
.links-heading,
.row-actions {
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
h2 {
  color: var(--color-heading);
  font-weight: 750;
  letter-spacing: -0.035em;
}

h1 {
  font-size: clamp(2rem, 5vw, 3rem);
}

.page-heading p:not(.eyebrow),
.links-heading p {
  margin-top: 8px;
  color: var(--color-muted);
}

.editor-layout {
  display: grid;
  grid-template-columns: minmax(230px, 0.7fr) minmax(0, 1.6fr);
  align-items: start;
  gap: 22px;
}

.section-list,
.editor-card {
  padding: clamp(18px, 3vw, 28px);
  border: 1px solid var(--color-border);
  border-radius: 18px;
  background: #fff;
  box-shadow: var(--color-shadow);
}

.list-hint {
  margin: 8px 0 16px;
  color: var(--color-muted);
  font-size: 0.9rem;
  line-height: 1.5;
}

.section-choice {
  display: grid;
  width: 100%;
  gap: 5px;
  margin-top: 6px;
  padding: 12px;
  border: 1px solid transparent;
  border-radius: 10px;
  color: var(--color-heading);
  background: transparent;
  cursor: pointer;
  text-align: left;
}

.section-choice:hover,
.section-choice.selected {
  border-color: var(--color-border);
  background: var(--color-background-mute);
}

.section-choice small,
.link-row small {
  color: var(--color-muted);
  overflow-wrap: anywhere;
}

.section-form {
  display: grid;
  gap: 8px;
}

.form-footer {
  align-items: flex-start;
}

.form-footer > :first-child {
  max-width: 180px;
}

.form-footer > :last-child {
  margin-top: 4px;
}

.form-actions {
  justify-content: flex-start;
  flex-wrap: wrap;
}

.links-heading {
  margin-bottom: 14px;
}

.link-list {
  display: grid;
  gap: 10px;
}

.link-row {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 16px;
  padding: 12px;
  border: 1px solid var(--color-border);
  border-radius: 12px;
}

.link-row > div:first-child {
  display: grid;
  gap: 4px;
}

.link-row strong {
  color: var(--color-heading);
}

.loading-state {
  padding: 44px;
  color: var(--color-muted);
  text-align: center;
}

.link-form {
  display: grid;
  gap: 8px;
}

@media (max-width: 800px) {
  .page-heading,
  .heading-actions {
    align-items: flex-start;
    flex-direction: column;
  }

  .editor-layout {
    grid-template-columns: 1fr;
  }
}

@media (max-width: 480px) {
  .form-footer {
    align-items: stretch;
    flex-direction: column;
  }
}
</style>
