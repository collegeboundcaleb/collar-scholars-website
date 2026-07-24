<script setup lang="ts">
// Explicitly importing images forces Vite to process and bundle them correctly
import emailImg from "@/assets/images/email.webp";
import instagramImg from "@/assets/images/instagram.webp";
import facebookImg from "@/assets/images/facebook.webp";
import hogsyncImg from "@/assets/images/hogsync.webp";
</script>

<template>
  <v-container fluid class="py-10 text-center">
    <h2 class="text-h3 mb-6 font-weight-medium">Contact</h2>
    <v-row
      justify="center"
      align="center"
      class="border rounded-xl mx-auto py-2 px-4"
      style="max-width: 450px; border-color: #a3a3a3 !important"
    >
      <v-col cols="auto">
        <a href="https://hogsync.uark.edu/csua/contact-us/" target="_blank">
          <!-- Notice the colon (:) before src to bind the JavaScript variable -->
          <v-img :src="emailImg" width="32" class="cursor-pointer mx-2"></v-img>
        </a>
      </v-col>
      <v-col cols="auto">
        <a href="https://www.instagram.com/collarscholars_uark/" target="_blank">
          <v-img :src="instagramImg" width="32" class="cursor-pointer mx-2"></v-img>
        </a>
      </v-col>
      <v-col cols="auto">
        <a
          href="https://www.facebook.com/people/Canine-Companions-Collar-Scholars-at-UARK/61557774277922/?_rdr"
          target="_blank"
        >
          <v-img :src="facebookImg" width="48" class="cursor-pointer mx-2"></v-img>
        </a>
      </v-col>
      <v-col cols="auto">
        <a href="https://hogsync.uark.edu/csua/home/" target="_blank">
          <v-img :src="hogsyncImg" width="48" class="cursor-pointer mx-2"></v-img>
        </a>
      </v-col>
    </v-row>
  </v-container>
</template>
