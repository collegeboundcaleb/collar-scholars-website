<script setup lang="ts">
import { type PropType } from 'vue';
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
</script>

<template>
  <div class="flip-card-container">
    <div class="flip-card-inner">
      <!-- FRONT OF CARD -->
      <v-card
        class="flip-card-front d-flex flex-column justify-end text-white pb-10 px-6 rounded-xl elevation-4"
      >
        <!-- Background Image dynamically applied via inline style -->
        <div
          class="bg-image-overlay"
          :style="{ backgroundImage: `url(${raiser.imageSrc})` }"
        ></div>

        <div class="content-wrapper">
          <h2 class="text-h4 font-weight-bold text-shadow-heavy mb-2">
            {{ raiser.raisersName }} & {{ raiser.dogName }}
          </h2>
          <p class="text-subtitle-1 text-shadow-heavy mb-6">{{ raiser.dateStr }}</p>
          <v-btn variant="outlined" color="white" rounded="pill" class="text-none px-6">
            Learn More
          </v-btn>
        </div>
      </v-card>

      <!-- BACK OF CARD -->
      <v-card
        class="flip-card-back bg-grey-lighten-4 pa-8 rounded-xl elevation-4 d-flex flex-column align-center text-center"
      >
        <v-img :src="ccLogo" max-width="60" class="mb-4 rounded-lg"></v-img>

        <h3 class="text-h4 font-weight-bold mb-4" style="line-height: 1.2">
          {{ raiser.raisersName }} & <br /><span class="font-weight-regular">{{
            raiser.dogName
          }}</span>
        </h3>

        <p class="text-body-2 text-grey-darken-3 mb-auto">
          {{ raiser.bio }}
        </p>

        <div class="d-flex align-center justify-center gap-4 mt-6 w-100">
          <v-btn
            color="black"
            rounded="pill"
            class="text-white text-none px-6 elevation-2"
          >
            Follow
          </v-btn>
          <a
            v-if="raiser.instagramLink"
            :href="raiser.instagramLink"
            target="_blank"
            class="social-icon"
          >
            <v-img :src="instaIcon" width="24"></v-img>
          </a>
          <a
            v-if="raiser.facebookLink"
            :href="raiser.facebookLink"
            target="_blank"
            class="social-icon"
          >
            <v-img :src="fbIcon" width="24"></v-img>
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
  max-width: 320px;
  height: 460px;
  perspective: 1000px;
  margin: 0 auto;
}

.flip-card-inner {
  width: 100%;
  height: 100%;
  position: relative;
  transition: transform 0.8s cubic-bezier(0.4, 0, 0.2, 1);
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
  background-size: cover;
  background-position: center;
  z-index: 0;
}

/* Ensure text is above the image */
.content-wrapper {
  position: relative;
  z-index: 1;
}

.text-shadow-heavy {
  text-shadow: -1px -1px 0 #000, 1px -1px 0 #000, -1px 1px 0 #000, 1px 1px 0 #000;
}

/* Social Icon Styling */
.social-icon {
  display: flex;
  align-items: center;
  justify-content: center;
  width: 40px;
  height: 40px;
  background-color: white;
  border-radius: 50%;
  box-shadow: 0 4px 8px rgba(0, 0, 0, 0.1);
  transition: transform 0.2s;
}

.social-icon:hover {
  transform: translateY(-2px) scale(1.05);
}

.gap-4 {
  gap: 16px;
}
</style>
