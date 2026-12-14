<script setup lang="ts">
// Explicitly importing images forces Vite to process and bundle them correctly
import emailImg from "@/assets/images/email.webp";
import instagramImg from "@/assets/images/instagram.webp";
import facebookImg from "@/assets/images/facebook.webp";
import hogsyncImg from "@/assets/images/hogsync.webp";
</script>

<template>
  <v-container fluid class="contact-section py-12 text-center">
    <p class="eyebrow">We’d love to hear from you</p>
    <h2 class="contact-title text-h3 mb-7 font-weight-bold">Connect with us</h2>
    <v-row
      justify="center"
      align="center"
      class="contact-links rounded-xl mx-auto py-2 px-4"
    >
      <v-col cols="auto">
        <a href="https://hogsync.uark.edu/csua/contact-us/" target="_blank" rel="noopener noreferrer" aria-label="Email us">
          <v-img :src="emailImg" width="32" class="cursor-pointer mx-2"></v-img>
        </a>
      </v-col>
      <v-col cols="auto">
        <a href="https://www.instagram.com/collarscholars_uark/" target="_blank" rel="noopener noreferrer" aria-label="Instagram">
          <v-img :src="instagramImg" width="32" class="cursor-pointer mx-2"></v-img>
        </a>
      </v-col>
      <v-col cols="auto">
        <a
          href="https://www.facebook.com/people/Canine-Companions-Collar-Scholars-at-UARK/61557774277922/?_rdr"
          target="_blank"
          rel="noopener noreferrer"
          aria-label="Facebook"
        >
          <v-img :src="facebookImg" width="48" class="cursor-pointer mx-2"></v-img>
        </a>
      </v-col>
      <v-col cols="auto">
        <a href="https://hogsync.uark.edu/csua/home/" target="_blank" rel="noopener noreferrer" aria-label="HogSync">
          <v-img :src="hogsyncImg" width="48" class="cursor-pointer mx-2"></v-img>
        </a>
      </v-col>
    </v-row>
  </v-container>
</template>

<style scoped>
.contact-section {
  border-top: 1px solid var(--color-border);
  background:
    radial-gradient(ellipse at 50% 100%, rgba(244, 201, 93, 0.12), transparent 30rem),
    #fff;
}

.eyebrow {
  margin-bottom: 10px;
  color: var(--color-accent);
  font-size: 0.76rem;
  font-weight: 750;
  letter-spacing: 0.12em;
  text-transform: uppercase;
}

.contact-title {
  color: var(--color-heading);
  letter-spacing: -0.04em;
}

.contact-links {
  width: fit-content;
  max-width: 100%;
  border: 1px solid var(--color-border);
  background: #fff;
  box-shadow: 0 8px 26px rgba(20, 43, 69, 0.06);
}

.contact-links a {
  display: inline-flex;
  min-width: 52px;
  min-height: 52px;
  align-items: center;
  justify-content: center;
  border-radius: 12px;
  transition:
    background 160ms ease,
    transform 160ms ease;
}

.contact-links a:hover {
  transform: translateY(-2px);
  background: var(--color-background-mute);
}

.contact-links :deep(.v-img) {
  object-fit: contain;
}
</style>
