<script setup lang="ts">
import { ref } from 'vue'
import type { RaiserCard } from '@/types/app'
import ccLogo from '@/assets/images/caninecompanionslogo.png'
import instaIcon from '@/assets/images/instagram.webp'
import fbIcon from '@/assets/images/facebook.webp'

defineProps<{ raiser: RaiserCard }>()

const imageLoaded = ref(false)
const flipped = ref(false)
</script>

<template>
  <div class="flip-card-container" :class="{ 'is-flipped': flipped }">
    <div class="flip-card-inner">
      <v-card
        class="flip-card-face flip-card-front"
        :aria-hidden="flipped"
        :inert="flipped"
        elevation="0"
      >
        <div class="bg-image-overlay" aria-hidden="true">
          <img
            :src="raiser.imageSrc"
            :alt="`${raiser.raisers_name} and ${raiser.dog_name}`"
            loading="lazy"
            :class="{ loaded: imageLoaded }"
            @load="imageLoaded = true"
          />
        </div>

        <div class="front-content">
          <span class="front-badge">
            <v-icon icon="mdi-paw" size="16" />
            {{ raiser.category === 'current' ? 'Current raiser' : 'Raiser alumni' }}
          </span>
          <div class="front-copy">
            <p v-if="raiser.date_label" class="front-date">{{ raiser.date_label }}</p>
            <h2 class="front-title">
              <span>{{ raiser.raisers_name }}</span>
              <span class="front-dog-name">{{ raiser.dog_name }}</span>
            </h2>
          </div>
          <v-btn
            class="flip-action front-action"
            append-icon="mdi-arrow-right"
            variant="flat"
            @click="flipped = true"
          >
            Meet the team
          </v-btn>
        </div>
      </v-card>

      <v-card
        class="flip-card-face flip-card-back"
        :aria-hidden="!flipped"
        :inert="!flipped"
        elevation="0"
      >
        <div class="back-brand">
          <v-img :src="ccLogo" alt="" class="partner-logo" />
          <span class="back-eyebrow">A little about this team</span>
        </div>

        <h3 class="back-title">
          <span>{{ raiser.raisers_name }}</span>
          <span class="back-dog-name">{{ raiser.dog_name }}</span>
        </h3>

        <div
          class="raiser-bio-scroll"
          tabindex="0"
          :aria-label="`About ${raiser.raisers_name} and ${raiser.dog_name}`"
        >
          <p class="raiser-bio">
            {{ raiser.bio || 'More about this Raiser and dog will be shared soon.' }}
          </p>
        </div>

        <div class="back-footer">
          <div class="social-links">
            <a
              v-if="raiser.instagram_url"
              :href="raiser.instagram_url"
              target="_blank"
              rel="noopener noreferrer"
              class="social-icon"
              :aria-label="`${raiser.raisers_name} on Instagram`"
            >
              <v-img :src="instaIcon" alt="" class="social-icon-img" />
            </a>
            <a
              v-if="raiser.facebook_url"
              :href="raiser.facebook_url"
              target="_blank"
              rel="noopener noreferrer"
              class="social-icon"
              :aria-label="`${raiser.raisers_name} on Facebook`"
            >
              <v-img :src="fbIcon" alt="" class="social-icon-img" />
            </a>
          </div>
          <v-btn
            class="flip-action back-action"
            prepend-icon="mdi-arrow-left"
            variant="tonal"
            @click="flipped = false"
          >
            Back to photo
          </v-btn>
        </div>
      </v-card>
    </div>
  </div>
</template>

<style scoped>
.flip-card-container {
  width: 100%;
  max-width: 360px;
  height: 500px;
  margin: 0 auto;
  perspective: 1600px;
  perspective-origin: center;
}

.flip-card-inner {
  position: relative;
  width: 100%;
  height: 100%;
  transform-style: preserve-3d;
  transition: transform 680ms cubic-bezier(0.22, 1, 0.36, 1);
  will-change: transform;
}

.flip-card-container.is-flipped .flip-card-inner {
  transform: rotateY(180deg);
}

.flip-card-face {
  position: absolute;
  inset: 0;
  width: 100%;
  height: 100%;
  overflow: hidden;
  border: 1px solid var(--color-border);
  border-radius: 26px !important;
  backface-visibility: hidden;
  -webkit-backface-visibility: hidden;
}

.flip-card-front {
  display: flex;
  align-items: flex-end;
  padding: 28px;
  color: #fff;
  background: #193550;
  box-shadow: 0 22px 48px rgba(20, 43, 69, 0.2) !important;
}

.bg-image-overlay {
  position: absolute;
  inset: 0;
  overflow: hidden;
}

.bg-image-overlay::after {
  position: absolute;
  inset: 0;
  background: linear-gradient(
    180deg,
    rgba(10, 25, 43, 0.06) 24%,
    rgba(10, 25, 43, 0.32) 56%,
    rgba(10, 25, 43, 0.94) 100%
  );
  content: '';
}

.bg-image-overlay img {
  display: block;
  width: 100%;
  height: 100%;
  object-fit: cover;
  object-position: center top;
  opacity: 0;
  filter: saturate(0.96);
  transform: scale(1.015);
  transition:
    opacity 240ms ease,
    transform 700ms cubic-bezier(0.22, 1, 0.36, 1);
}

.bg-image-overlay img.loaded {
  opacity: 1;
}

.flip-card-container:not(.is-flipped):hover .bg-image-overlay img.loaded {
  transform: scale(1.055);
}

.front-content {
  position: relative;
  z-index: 1;
  display: flex;
  flex-direction: column;
  align-items: flex-start;
  width: 100%;
  gap: 18px;
}

.front-badge {
  display: inline-flex;
  align-items: center;
  gap: 7px;
  padding: 7px 12px;
  border: 1px solid rgba(255, 255, 255, 0.32);
  border-radius: 999px;
  background: rgba(15, 35, 57, 0.48);
  color: #fff;
  font-size: 0.76rem;
  font-weight: 700;
  letter-spacing: 0.04em;
  backdrop-filter: blur(12px);
}

.front-copy {
  width: 100%;
  overflow-wrap: anywhere;
}

.front-date {
  margin-bottom: 5px;
  color: rgba(255, 255, 255, 0.82);
  font-size: 0.9rem;
  font-weight: 600;
}

.front-title {
  display: flex;
  flex-direction: column;
  gap: 3px;
  margin: 0;
  color: #fff;
  font-size: clamp(1.65rem, 7vw, 2.15rem);
  font-weight: 750;
  letter-spacing: -0.045em;
  line-height: 1.08;
  text-shadow: 0 2px 18px rgba(0, 0, 0, 0.28);
}

.front-dog-name {
  color: rgba(255, 255, 255, 0.84);
  font-size: 0.82em;
  font-weight: 500;
  letter-spacing: -0.025em;
}

.flip-action {
  min-height: 44px;
  border-radius: 999px;
  font-weight: 700;
  letter-spacing: 0;
  text-transform: none;
  transition:
    transform 160ms ease,
    box-shadow 160ms ease,
    background-color 160ms ease;
}

.flip-action:hover {
  transform: translateY(-2px);
}

.front-action {
  color: var(--color-heading);
  background: var(--color-cta);
  box-shadow: 0 8px 20px rgba(10, 25, 43, 0.2);
}

.front-action:hover {
  background: var(--color-cta-hover);
}

.flip-card-back {
  display: flex;
  flex-direction: column;
  align-items: stretch;
  padding: 24px;
  background: radial-gradient(ellipse at 50% 0%, rgba(32, 113, 184, 0.08), transparent 58%), #fff;
  box-shadow: 0 22px 48px rgba(20, 43, 69, 0.14) !important;
  transform: rotateY(180deg);
}

.back-brand {
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 9px;
}

.partner-logo {
  width: 54px;
  height: 54px;
  padding: 7px;
  border: 1px solid rgba(23, 58, 91, 0.08);
  border-radius: 15px;
  background: #f2f6fa;
}

.back-eyebrow {
  color: var(--color-accent);
  font-size: 0.68rem;
  font-weight: 750;
  letter-spacing: 0.12em;
  text-transform: uppercase;
}

.back-title {
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 2px;
  margin: 12px 0 0;
  color: var(--color-heading);
  font-size: 1.35rem;
  font-weight: 750;
  letter-spacing: -0.035em;
  line-height: 1.18;
  overflow-wrap: anywhere;
  text-align: center;
}

.back-dog-name {
  color: var(--color-accent);
  font-size: 0.9em;
  font-weight: 500;
}

.raiser-bio-scroll {
  flex: 1 1 auto;
  min-height: 0;
  width: 100%;
  margin: 15px 0;
  padding: 0 8px 0 2px;
  overflow-y: auto;
  overscroll-behavior: contain;
  scrollbar-color: rgba(23, 58, 91, 0.3) transparent;
  scrollbar-width: thin;
  text-align: left;
}

.raiser-bio-scroll:focus-visible {
  border-radius: 8px;
  outline: 2px solid var(--color-accent);
  outline-offset: 3px;
}

.raiser-bio {
  margin: 0;
  color: var(--color-muted);
  font-size: 0.93rem;
  line-height: 1.7;
  overflow-wrap: anywhere;
  white-space: pre-line;
}

.back-footer {
  display: flex;
  flex: 0 0 auto;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  min-height: 44px;
}

.social-links {
  display: flex;
  align-items: center;
  gap: 10px;
}

.social-icon {
  display: grid;
  width: 40px;
  height: 40px;
  place-items: center;
  border: 1px solid rgba(23, 58, 91, 0.1);
  border-radius: 50%;
  background: #fff;
  box-shadow: 0 5px 14px rgba(2, 6, 23, 0.08);
  transition:
    transform 150ms ease,
    box-shadow 150ms ease;
}

.social-icon:hover {
  transform: translateY(-2px);
  box-shadow: 0 8px 18px rgba(2, 6, 23, 0.12);
}

.social-icon-img {
  width: 30px;
  height: 30px;
  border-radius: 50%;
}

.back-action {
  color: var(--color-accent);
  background: rgba(32, 113, 184, 0.09);
}

@media (max-width: 420px) {
  .flip-card-container {
    height: 480px;
  }

  .flip-card-front {
    padding: 24px;
  }

  .flip-card-back {
    padding: 20px;
  }
}

@media (prefers-reduced-motion: reduce) {
  .flip-card-inner,
  .bg-image-overlay img,
  .flip-action,
  .social-icon {
    transition-duration: 1ms;
  }
}
</style>
