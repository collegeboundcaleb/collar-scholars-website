<script setup lang="ts">
import { computed } from 'vue'
import { usePublicPageContent } from '@/composables/usePublicPageContent'
import { defaultHomePageContent } from '@/services/publicPageContent'
import groupPic from '../../assets/images/groupPicture.jpg'
import aboutPic from '../../assets/images/about-pic.png'

const { content, errorMessage } = usePublicPageContent('home')
const home = computed(() => content.value.home ?? defaultHomePageContent)
const heroButtons = computed(() =>
  home.value.heroButtons.filter((button) => button.label.trim() && button.url.trim()),
)

function isExternal(url: string) {
  return /^https?:\/\//i.test(url)
}
</script>

<template>
  <div>
    <v-alert v-if="errorMessage" type="warning" variant="tonal" class="home-content-warning">
      The latest home-page content could not be loaded. Showing the saved default content.
      {{ errorMessage }}
    </v-alert>
    <v-img
      :src="home.heroImageUrl || groupPic"
      cover
      position="center 35%"
      class="d-flex align-center justify-center text-center text-white hero-bg"
      height="95vh"
      gradient="to bottom, rgba(0,0,0,.2), rgba(0,0,0,.4)"
    >
      <v-container>
        <h1 class="hero-title text-shadow mb-4">
          {{ home.heroTitle }}
        </h1>
        <p class="hero-subtitle text-shadow-light mb-8">
          {{ home.heroSubtitle }}
        </p>

        <div class="d-flex justify-center flex-wrap gap-6 mt-12">
          <v-btn
            v-for="button in heroButtons"
            :key="button.id"
            :to="!isExternal(button.url) ? button.url : undefined"
            :href="isExternal(button.url) ? button.url : undefined"
            :target="isExternal(button.url) ? '_blank' : undefined"
            :rel="isExternal(button.url) ? 'noopener noreferrer' : undefined"
            color="#FFD166"
            size="x-large"
            rounded="pill"
            class="hero-cta font-weight-bold mx-2 mb-3"
          >
            {{ button.label }}
          </v-btn>
        </div>
      </v-container>
    </v-img>

    <!-- About Section -->
    <v-container id="about" class="about-section py-16">
      <h2 class="about-title text-h2 text-left mb-4 font-weight-black">{{ home.aboutTitle }}</h2>
      <v-row align="center" justify="start" class="about-row px-0">
        <v-col cols="12" md="6" class="about-photo-column">
          <v-img
            :src="home.aboutImageUrl || aboutPic"
            alt="Collar Scholars members with a service dog in training"
            aspect-ratio="1.31"
            cover
            class="about-image rounded-xl mx-auto elevation-4"
          ></v-img>
          <p class="about-photo-caption">{{ home.aboutPhotoCaption }}</p>
        </v-col>
        <v-col cols="12" md="6" class="about-copy-column">
          <p class="about-intro">
            {{ home.aboutIntro }}
          </p>
          <h3 class="about-subtitle">{{ home.aboutSubheading }}</h3>
          <ul class="about-roles">
            <li v-for="role in home.aboutRoles" :key="role.id">
              <strong>{{ role.title }}</strong>
              <span>{{ role.description }}</span>
            </li>
          </ul>
          <p class="about-closing">{{ home.aboutClosing }}</p>
        </v-col>
      </v-row>
    </v-container>
  </div>
</template>

<style scoped>
.home-content-warning {
  margin: 16px auto;
  max-width: 1200px;
}

.hero-bg {
  min-height: min(760px, calc(100svh - 72px));
  box-shadow: inset 0 0 150px rgba(8, 24, 42, 0.58);
}

.text-shadow {
  text-shadow: 0 3px 22px rgba(0, 0, 0, 0.44);
}

.text-shadow-light {
  text-shadow: 0 2px 12px rgba(0, 0, 0, 0.48);
}

.line-height-relaxed {
  line-height: 1.75;
}

.about-title {
  position: relative;
  width: fit-content;
  margin-bottom: 20px !important;
  color: var(--color-heading);
  letter-spacing: -0.04em;
}

.about-title::after {
  display: block;
  width: 54px;
  height: 4px;
  margin-top: 14px;
  content: '';
  background: var(--color-cta);
  border-radius: 999px;
}

.about-section {
  max-width: 1320px;
}

.about-photo-column {
  display: grid;
  gap: 12px;
}

.about-image {
  width: 100%;
  overflow: hidden;
  border: 1px solid rgba(20, 43, 69, 0.08);
  box-shadow: var(--color-shadow) !important;
}

.about-photo-caption {
  color: var(--color-muted);
  font-size: 0.9rem;
  text-align: center;
}

.about-copy-column {
  padding-left: clamp(20px, 4vw, 54px) !important;
}

.about-intro {
  margin-bottom: 24px;
  color: var(--color-heading);
  font-size: clamp(1.05rem, 1.3vw, 1.2rem);
  font-weight: 550;
  line-height: 1.65;
}

.about-subtitle {
  margin-bottom: 14px;
  color: var(--color-heading);
  font-size: 1.15rem;
  font-weight: 750;
}

.about-roles {
  display: grid;
  gap: 14px;
  margin: 0;
  padding: 0;
  list-style: none;
}

.about-roles li {
  display: grid;
  grid-template-columns: minmax(130px, 0.75fr) minmax(0, 1.4fr);
  gap: 12px;
  padding: 12px 0 12px 14px;
  border-left: 3px solid var(--color-cta);
  color: var(--color-muted);
  line-height: 1.55;
}

.about-roles strong {
  color: var(--color-accent);
  font-weight: 700;
}

.about-closing {
  margin-top: 20px;
  color: var(--color-muted);
  line-height: 1.65;
}

.hero-title {
  max-width: 900px;
  margin-right: auto;
  margin-left: auto;
  font-size: clamp(2.5rem, 6vw, 4.65rem);
  font-weight: 700;
  letter-spacing: -0.04em;
  line-height: 1.08;
  text-wrap: balance;
}

.hero-subtitle {
  max-width: 760px;
  margin-right: auto;
  margin-left: auto;
  color: rgba(255, 255, 255, 0.94);
  font-size: clamp(1.15rem, 2.3vw, 1.7rem);
  line-height: 1.55;
  text-wrap: balance;
}

.hero-cta {
  color: var(--color-heading) !important;
  background: var(--color-cta) !important;
  box-shadow: 0 10px 24px rgba(20, 43, 69, 0.18) !important;
}

.hero-cta:hover {
  background: var(--color-cta-hover) !important;
}

.about-row {
  row-gap: 32px;
}

@media (max-width: 600px) {
  .hero-bg {
    min-height: 660px !important;
    height: calc(100svh - 72px) !important;
  }

  .hero-title {
    font-size: clamp(2.35rem, 10.5vw, 3.4rem);
  }

  .about-row {
    padding-right: 4px !important;
    padding-left: 4px !important;
  }

  .about-copy-column {
    padding-left: 12px !important;
  }

  .about-roles li {
    grid-template-columns: 1fr;
    gap: 4px;
  }
}
</style>
