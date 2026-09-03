<script setup lang="ts">
import { type PropType, ref } from 'vue';
import type { Raiser } from '../../types/raisers.ts'
import ccLogo from '@/assets/images/caninecompanionslogo.png';
import instaIcon from '@/assets/images/instagram.webp';
import fbIcon from '@/assets/images/facebook.webp';

defineProps({
  raiser: {
    type: Object as PropType<Raiser>,
    required: true
  }
});

// local state for image load reveal
const imageLoaded = ref(false);
</script>

<template>
  <div class="flip-card-container">
    <div class="flip-card-inner">
      <!-- FRONT OF CARD -->
      <v-card
        class="flip-card-front d-flex flex-column justify-end text-white pb-10 px-6 rounded-xl elevation-6"
      >
        <!-- Background Image dynamically applied via an img for lazy-loading -->
        <div class="bg-image-overlay" role="img" :aria-label="`${raiser.raisersName} & ${raiser.dogName}`">
          <img
            :src="raiser.imageSrc"
            loading="lazy"
            :alt="`${raiser.raisersName} & ${raiser.dogName}`"
            :class="{ loaded: imageLoaded }"
            @load="imageLoaded = true"
          />
        </div>

        <div class="content-wrapper">
          <h2 class="text-h4 font-weight-bold mb-2">
            {{ raiser.raisersName }} & {{ raiser.dogName }}
          </h2>
          <p class="text-subtitle-1 mb-6">{{ raiser.dateStr }}</p>
          <v-btn variant="contained" style="background: var(--color-accent); color: #fff; border-radius: 999px;" class="text-none px-6">
            Learn More
          </v-btn>
        </div>
      </v-card>

      <!-- BACK OF CARD -->
      <v-card
        class="flip-card-back bg-grey-lighten-4 pa-8 rounded-xl elevation-4 d-flex flex-column align-center text-center"
      >
        <v-img :src="ccLogo" max-width="64" class="mb-4 rounded-lg"></v-img>

        <h3 class="text-h5 font-weight-bold mb-3" style="line-height: 1.2">
          {{ raiser.raisersName }}
          <br /><span class="font-weight-regular">{{ raiser.dogName }}</span>
        </h3>

        <p class="text-body-2 text-grey-darken-3 mb-auto">
          {{ raiser.bio }}
        </p>

        <div class="d-flex align-center justify-center gap-4 mt-6 w-100">
          <v-btn
            style="background: var(--color-accent-2); color: #111; border-radius: 999px;"
            class="text-none px-6 elevation-2"
          >
            Follow
          </v-btn>
          <a v-if="raiser.instagramLink" :href="raiser.instagramLink" target="_blank" class="social-icon" aria-label="Instagram">
            <v-img :src="instaIcon" class="social-icon-img rounded-full" lazy-src="" :alt="'Instagram'"></v-img>
          </a>
          <a v-if="raiser.facebookLink" :href="raiser.facebookLink" target="_blank" class="social-icon" aria-label="Facebook">
            <v-img :src="fbIcon" class="social-icon-img rounded-full" lazy-src="" :alt="'Facebook'"></v-img>
          </a>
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
  height: 480px;
  perspective: 1200px;
  margin: 0 auto;
}

.flip-card-inner {
  width: 100%;
  height: 100%;
  position: relative;
  transition: transform 0.35s cubic-bezier(0.2, 0.8, 0.2, 1);
  transform-style: preserve-3d;
}

.flip-card-container:hover .flip-card-inner {
  transform: rotateY(180deg);
}

.flip-card-front,
.flip-card-back {
  width: 100%;
  height: 100%;
  position: absolute;
  backface-visibility: hidden;
  overflow: hidden;
  border-radius: 16px;
}

.flip-card-back {
  transform: rotateY(180deg);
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
  background: linear-gradient(135deg, rgba(10,10,10,0.28), rgba(10,10,10,0.12));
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
</style>
