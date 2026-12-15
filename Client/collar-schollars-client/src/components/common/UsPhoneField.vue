<script setup lang="ts">
import { isUsPhoneInput, formatUsPhone } from "@/lib/usPhone";

const props = withDefaults(
  defineProps<{
    modelValue: string;
    label?: string;
    hint?: string;
  }>(),
  {
    label: "Phone number",
    hint: "Enter a 10-digit U.S. phone number.",
  },
);

const emit = defineEmits<{
  "update:modelValue": [value: string];
}>();

function updateValue(value: string | null) {
  const nextValue = value ?? "";
  if (!isUsPhoneInput(nextValue) || nextValue.replace(/\D/g, "").length > 10) {
    emit("update:modelValue", props.modelValue);
    return;
  }
  emit("update:modelValue", formatUsPhone(nextValue));
}
</script>

<template>
  <v-text-field
    :model-value="modelValue"
    :label="label"
    :hint="hint"
    type="tel"
    autocomplete="tel"
    maxlength="14"
    clearable
    variant="outlined"
    @update:model-value="updateValue"
  />
</template>
