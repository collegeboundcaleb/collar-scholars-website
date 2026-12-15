<script setup lang="ts">
import donateImage from "../../assets/images/donateImageStash.png";
import PublicPageActions from "@/components/common/PublicPageActions.vue";
import { usePublicPageContent } from "@/composables/usePublicPageContent";

const { content, errorMessage } = usePublicPageContent("support");

function isPdf(url: string) {
  return /\.pdf(?:$|[?#])/i.test(url);
}
</script>

<template>
  <div class="support-page">
    <section class="support-bg py-16 d-flex align-center">
      <v-container>
        <v-row align="center" justify="center" class="support-row">
          <v-col cols="12" md="6" class="d-flex justify-center text-side">
            <v-card
              class="support-card pa-7 pa-md-10 rounded-xl text-center border-card"
              max-width="600"
            >
              <p class="eyebrow">{{ content.eyebrow }}</p>
              <h1 class="text-h3 font-weight-bold mb-4 support-title">
                {{ content.title }}
              </h1>

              <p class="support-copy text-body-1 mb-8 line-height-relaxed">
                {{ content.description }}
              </p>

              <PublicPageActions :buttons="content.mainButtons" appearance="blue" />
            </v-card>
          </v-col>

          <v-col cols="12" md="6" class="d-flex justify-center mt-6 mt-md-0 image-side">
            <iframe
              v-if="content.mainImageUrl && isPdf(content.mainImageUrl)"
              :src="content.mainImageUrl"
              title="Support page flyer"
              class="support-pdf"
            />
            <v-img
              v-else
              :src="content.mainImageUrl || donateImage"
              alt="Service dog or current fundraiser flyer"
              max-width="540"
              class="support-image rounded-xl"
            />
          </v-col>
        </v-row>
        <v-alert v-if="errorMessage" type="warning" variant="tonal" class="mt-8">
          The latest page content could not be loaded. Showing the saved default content.
          {{ errorMessage }}
        </v-alert>
      </v-container>
    </section>

    <v-container v-if="content.sections.length" class="support-sections py-14" max-width="1080">
      <v-card
        v-for="(section, index) in content.sections"
        :key="section.id"
        class="support-section rounded-xl"
        variant="flat"
      >
        <div class="support-section-copy">
          <h2>{{ section.title }}</h2>
          <p>{{ section.body }}</p>
          <PublicPageActions :buttons="section.buttons" appearance="blue" />
        </div>
        <iframe
          v-if="section.imageUrl && isPdf(section.imageUrl)"
          :src="section.imageUrl"
          :title="`${section.title} flyer`"
          class="section-pdf"
        />
        <v-img
          v-else-if="section.imageUrl"
          :src="section.imageUrl"
          :alt="`${section.title} flyer`"
          class="section-image rounded-xl"
          cover
        />
        <span class="section-number" aria-hidden="true">{{ String(index + 1).padStart(2, "0") }}</span>
      </v-card>
    </v-container>
  </div>
</template>

<style scoped>
.support-bg {
  min-height: 78vh;
  background:
    radial-gradient(ellipse at 10% 12%, rgba(244, 201, 93, 0.18), transparent 28rem),
    linear-gradient(145deg, #f3f7fc, #ffffff 58%, #edf5f5);
}

.border-card {
  border: 1px solid var(--color-border);
  background: rgba(255, 255, 255, 0.94);
  box-shadow: var(--color-shadow);
}

.support-row {
  gap: 24px;
}

.line-height-relaxed {
  line-height: 1.75;
}

.eyebrow {
  margin-bottom: 12px;
  color: var(--color-accent);
  font-size: 0.78rem;
  font-weight: 750;
  letter-spacing: 0.12em;
  text-transform: uppercase;
}

.support-title {
  color: var(--color-heading);
  letter-spacing: -0.045em;
  line-height: 1.12;
}

.support-copy {
  color: var(--color-muted);
}

.support-image {
  width: 100%;
  min-height: 320px;
  overflow: hidden;
  border: 1px solid rgba(20, 43, 69, 0.08);
  box-shadow: var(--color-shadow);
}

.support-pdf,
.section-pdf {
  width: 100%;
  min-height: 440px;
  border: 0;
  border-radius: 18px;
  background: #fff;
  box-shadow: var(--color-shadow);
}

.support-sections {
  display: grid;
  gap: 22px;
}

.support-section {
  position: relative;
  display: grid;
  grid-template-columns: minmax(0, 1fr) minmax(260px, 0.9fr);
  align-items: center;
  gap: 28px;
  padding: clamp(24px, 5vw, 48px);
  overflow: hidden;
  border: 1px solid var(--color-border);
  background: #fff;
  box-shadow: var(--color-shadow);
}

.support-section-copy {
  display: grid;
  justify-items: start;
  gap: 16px;
}

.support-section-copy h2 {
  color: var(--color-heading);
  font-size: clamp(1.5rem, 3vw, 2.2rem);
  font-weight: 750;
  letter-spacing: -0.035em;
}

.support-section-copy > p {
  color: var(--color-muted);
  line-height: 1.7;
  white-space: pre-line;
}

.section-image {
  width: 100%;
  min-height: 280px;
  border: 1px solid var(--color-border);
}

.section-number {
  position: absolute;
  top: 12px;
  right: 20px;
  color: rgba(20, 43, 69, 0.08);
  font-size: 4rem;
  font-weight: 800;
  line-height: 1;
  pointer-events: none;
}

@media (min-width: 960px) {
  .text-side .border-card {
    width: 100%;
  }

  .image-side {
    padding-left: 12px;
  }
}

@media (max-width: 600px) {
  .support-bg {
    padding-top: 48px !important;
    padding-bottom: 48px !important;
  }

  .support-title {
    font-size: 2rem !important;
  }

  .support-section {
    grid-template-columns: 1fr;
  }

  .support-pdf,
  .section-pdf {
    min-height: 340px;
  }
}
</style>
