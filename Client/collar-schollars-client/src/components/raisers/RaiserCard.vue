<script setup lang="ts">
import { ref } from "vue";
import type { RaiserCard } from "@/types/app";
import ccLogo from "@/assets/images/caninecompanionslogo.png";
import instaIcon from "@/assets/images/instagram.webp";
import fbIcon from "@/assets/images/facebook.webp";

defineProps<{ raiser: RaiserCard }>();

// local state for image load reveal
const imageLoaded = ref(false);
const flipped = ref(false);
</script>

<template>
  <div class="flip-card-container" :class="{ 'is-flipped': flipped }">
    <div class="flip-card-inner">
      <!-- FRONT OF CARD -->
      <v-card
        class="flip-card-front d-flex flex-column justify-end text-white pb-10 px-6 rounded-xl elevation-6"
      >
        <!-- Background Image dynamically applied via an img for lazy-loading -->
        <div class="bg-image-overlay" role="img" :aria-label="`${raiser.raisers_name} & ${raiser.dog_name}`">
          <img
            :src="raiser.imageSrc"
            loading="lazy"
            :alt="`${raiser.raisers_name} & ${raiser.dog_name}`"
            :class="{ loaded: imageLoaded }"
            @load="imageLoaded = true"
          />
        </div>

        <div class="content-wrapper">
          <h2 class="text-h4 font-weight-bold mb-2">
            {{ raiser.raisers_name }} & {{ raiser.dog_name }}
          </h2>
          <p class="text-subtitle-1 mb-6">{{ raiser.date_label }}</p>
          <v-btn variant="flat" class="learn-more-btn text-none px-6" @click="flipped = true">
            Learn more
          </v-btn>
        </div>
      </v-card>

      <!-- BACK OF CARD -->
      <v-card
        class="flip-card-back pa-8 rounded-xl d-flex flex-column align-center text-center"
      >
        <v-img :src="ccLogo" max-width="64" class="partner-logo mb-4 rounded-lg"></v-img>

        <h3 class="text-h5 font-weight-bold mb-3 back-title">
          {{ raiser.raisers_name }}
          <br /><span class="font-weight-regular">{{ raiser.dog_name }}</span>
        </h3>

        <p class="text-body-2 mb-auto">
          {{ raiser.bio }}
        </p>

        <div class="d-flex align-center justify-center gap-4 mt-6 w-100">
          <a v-if="raiser.instagram_url" :href="raiser.instagram_url" target="_blank" rel="noopener noreferrer" class="social-icon" aria-label="Instagram">
            <v-img :src="instaIcon" class="social-icon-img rounded-full" lazy-src="" :alt="'Instagram'"></v-img>
          </a>
          <a v-if="raiser.facebook_url" :href="raiser.facebook_url" target="_blank" rel="noopener noreferrer" class="social-icon" aria-label="Facebook">
            <v-img :src="fbIcon" class="social-icon-img rounded-full" lazy-src="" :alt="'Facebook'"></v-img>
          </a>
          <v-btn variant="text" class="back-btn text-none" @click="flipped = false">
            Back
          </v-btn>
        </div>
      </v-card>
    </div>
  </div>
</template>

<style scoped>
/* 3D Flip Mechanics */
.flip-card-container {
  width: 100%;
  max-width: 360px;
  height: 470px;
  perspective: 1400px;
  margin: 0 auto;
}

.flip-card-inner {
  width: 100%;
  height: 100%;
  position: relative;
  transition: transform 0.55s cubic-bezier(0.2, 0.8, 0.2, 1);
  transform-style: preserve-3d;
}

.flip-card-container:hover .flip-card-inner,
.flip-card-container.is-flipped .flip-card-inner {
  transform: rotateY(180deg);
}

.flip-card-front,
.flip-card-back {
  width: 100%;
  height: 100%;
  position: absolute;
  backface-visibility: hidden;
  overflow: hidden;
  border-radius: 20px;
}

.flip-card-front {
  box-shadow: 0 20px 44px rgba(20, 43, 69, 0.18) !important;
}

.flip-card-back {
  transform: rotateY(180deg);
  border: 1px solid var(--color-border);
  background: #fff;
  box-shadow: 0 20px 44px rgba(20, 43, 69, 0.12) !important;
}

/* Image Background Handling */
.bg-image-overlay {
  position: absolute;
  top: 0;
  left: 0;
  right: 0;
  bottom: 0;
  z-index: 0;
  overflow: hidden;
}

.bg-image-overlay::after{
  content: "";
  position: absolute;
  inset: 0;
  background: linear-gradient(0deg, rgba(10, 25, 43, 0.84), rgba(10, 25, 43, 0.04) 76%);
  pointer-events: none;
}

.bg-image-overlay img{
  width: 100%;
  height: 100%;
  object-fit: cover;
  object-position: center top;
  display: block;
  filter: saturate(0.95) contrast(1.02);
  opacity: 0;
  transition: opacity 200ms ease, transform 300ms cubic-bezier(0.2,0.8,0.2,1);
  will-change: opacity, transform;
}

.bg-image-overlay img.loaded{
  opacity: 1;
}

/* Ensure text is above the image */
.content-wrapper {
  position: relative;
  z-index: 1;
}

.content-wrapper h2 {
  letter-spacing: -0.035em;
  text-shadow: 0 2px 18px rgba(0, 0, 0, 0.32);
}

.content-wrapper p {
  color: rgba(255, 255, 255, 0.84);
}

.learn-more-btn {
  border-radius: 999px;
  color: var(--color-heading);
  background: var(--color-cta);
  font-weight: 700;
}

.learn-more-btn:hover {
  background: var(--color-cta-hover);
}

.partner-logo {
  width: 64px;
  height: 64px;
  padding: 8px;
  background: #f2f6fa;
}

.back-title {
  color: var(--color-heading);
  line-height: 1.2;
}

.flip-card-back p {
  color: var(--color-muted);
  line-height: 1.6;
}

.back-btn {
  color: var(--color-accent);
  font-weight: 700;
}

.text-shadow-heavy {
  text-shadow: 0 2px 10px rgba(0,0,0,0.25);
}

/* Social Icon Styling */
.social-icon {
  display: flex;
  align-items: center;
  justify-content: center;
  width: 40px;
  height: 40px;
  background-color: #fff;
  border-radius: 50%;
  box-shadow: 0 6px 18px rgba(2,6,23,0.08);
  transition: transform 0.12s ease, box-shadow 0.12s ease;
}

.social-icon:hover {
  transform: translateY(-3px) scale(1.06);
  box-shadow: 0 10px 24px rgba(2,6,23,0.12);
}

.gap-4 {
  gap: 16px;
}

@media (max-width: 420px) {
  .flip-card-container {
    height: 440px;
  }
}
</style>
