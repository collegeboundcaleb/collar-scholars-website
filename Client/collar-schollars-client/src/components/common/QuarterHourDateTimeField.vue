<script setup lang="ts">
import { computed, ref, watch } from "vue";

const props = defineProps<{
  modelValue: string;
  label: string;
}>();

const emit = defineEmits<{
  "update:modelValue": [value: string];
}>();

const dateValue = ref("");
const timeValue = ref("");
let lastEmittedValue: string | undefined;
const timeOptions = computed(() =>
  Array.from({ length: 96 }, (_, index) => {
    const hour = (Math.floor(index / 4) + 6) % 24;
    const minute = (index % 4) * 15;
    const value = `${String(hour).padStart(2, "0")}:${String(minute).padStart(2, "0")}`;
    const title = new Intl.DateTimeFormat("en-US", {
      hour: "numeric",
      minute: "2-digit",
      timeZone: "UTC",
    }).format(new Date(Date.UTC(2000, 0, 1, hour, minute)));
    return { title, value };
  }),
);

function syncFromModel(value: string) {
  const [date = "", time = ""] = value.split("T");
  dateValue.value = date;
  timeValue.value = time.slice(0, 5);
}

function updateModel() {
  const value = dateValue.value && timeValue.value
    ? `${dateValue.value}T${timeValue.value}`
    : "";
  lastEmittedValue = value;
  emit("update:modelValue", value);
}

watch(
  () => props.modelValue,
  (value) => {
    if (value === lastEmittedValue) return;
    lastEmittedValue = value;
    syncFromModel(value);
  },
  { immediate: true },
);
</script>

<template>
  <div class="date-time-fields">
    <v-text-field
      v-model="dateValue"
      :label="`${label} date`"
      type="date"
      required
      variant="outlined"
      @update:model-value="updateModel"
    />
    <v-select
      v-model="timeValue"
      :label="`${label} time`"
      :items="timeOptions"
      required
      variant="outlined"
      @update:model-value="updateModel"
    />
  </div>
</template>

<style scoped>
.date-time-fields {
  display: grid;
  grid-template-columns: minmax(0, 1fr) minmax(0, 0.8fr);
  gap: 12px;
}

@media (max-width: 520px) {
  .date-time-fields {
    grid-template-columns: 1fr;
    gap: 0;
  }
}
</style>
