<script setup lang="ts">
import { usePublicPageContent } from "@/composables/usePublicPageContent";

const { content, errorMessage } = usePublicPageContent("events");
</script>

<template>
  <div class="events-page-bg py-16">
    <v-container>
      <v-card
        class="mx-auto pa-4 pa-md-8 rounded-xl events-card"
        max-width="1080"
      >
        <div class="text-center mb-8">
          <p class="eyebrow">{{ content.eyebrow }}</p>
          <h1 class="text-h3 font-weight-bold mb-4 events-title">
            {{ content.title }}
          </h1>
          <p
            class="text-body-1 text-md-h6 font-weight-regular line-height-relaxed events-description mx-auto"
          >
            {{ content.description }}
          </p>
        </div>

        <v-alert v-if="errorMessage" type="warning" variant="tonal" class="mb-6">
          The latest page content could not be loaded. Showing the saved default content.
          {{ errorMessage }}
        </v-alert>

        <div class="calendar-container rounded-xl overflow-hidden">
          <iframe
            :src="content.calendarUrl"
            class="w-100"
            height="600"
            frameborder="0"
            scrolling="no"
            loading="lazy"
            title="Collar Scholars Event Calendar"
          ></iframe>
        </div>
      </v-card>
    </v-container>
  </div>
</template>

<style scoped>
.events-page-bg {
  background:
    radial-gradient(ellipse at 90% 2%, rgba(244, 201, 93, 0.15), transparent 28rem),
    var(--color-background);
  min-height: 85vh;
  display: flex;
  align-items: center;
}

.events-card {
  width: 100%;
  border: 1px solid var(--color-border);
  background: rgba(255, 255, 255, 0.94) !important;
  box-shadow: var(--color-shadow) !important;
}

.eyebrow {
  margin: 0 0 12px;
  color: var(--color-accent);
  font-size: 0.78rem;
  font-weight: 750;
  letter-spacing: 0.12em;
  text-transform: uppercase;
}

.events-title {
  color: var(--color-heading);
  letter-spacing: -0.045em;
}

.events-description {
  max-width: 760px;
  color: var(--color-muted);
  line-height: 1.75;
}

.calendar-container {
  border: 1px solid var(--color-border);
  background: #f0f4f8;
  box-shadow: 0 12px 30px rgba(20, 43, 69, 0.08);
}

.calendar-container iframe {
  display: block;
  min-height: 600px;
  border: 0;
}

@media (max-width: 600px) {
  .events-page-bg {
    padding-top: 48px !important;
    padding-bottom: 48px !important;
  }

  .calendar-container iframe {
    min-height: 520px;
  }
}
</style>
