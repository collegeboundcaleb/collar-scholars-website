<script setup lang="ts">
import { computed } from "vue";
import type { PublicPageButton } from "@/types/publicPages";

const props = withDefaults(
  defineProps<{
    buttons: PublicPageButton[];
    appearance?: "outline" | "blue";
  }>(),
  { appearance: "outline" },
);

const visibleButtons = computed(() =>
  props.buttons.filter((button) => button.label.trim() && button.url.trim()),
);

function isExternal(url: string) {
  return /^https?:\/\//i.test(url);
}
</script>

<template>
  <div v-if="visibleButtons.length" class="page-actions">
    <v-btn
      v-for="button in visibleButtons"
      :key="button.id"
      :to="!isExternal(button.url) ? button.url : undefined"
      :href="isExternal(button.url) ? button.url : undefined"
      :target="isExternal(button.url) ? '_blank' : undefined"
      :rel="isExternal(button.url) ? 'noopener noreferrer' : undefined"
      :variant="appearance === 'blue' ? 'flat' : 'outlined'"
      class="page-action"
      :class="{ 'page-action-blue': appearance === 'blue' }"
    >
      {{ button.label }}
    </v-btn>
  </div>
</template>

<style scoped>
.page-actions {
  display: flex;
  flex-wrap: wrap;
  justify-content: center;
  gap: 12px;
}

.page-action {
  min-height: 46px;
  padding: 0 20px;
  border-radius: 999px;
  color: var(--color-accent);
  font-weight: 700;
  letter-spacing: 0;
  text-transform: none;
}

.page-action-blue {
  color: #fff !important;
  background: var(--color-accent) !important;
}

.page-action-blue:hover {
  background: #104f89 !important;
}
</style>
