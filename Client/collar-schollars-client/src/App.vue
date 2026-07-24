<script setup lang="ts">
import { RouterView } from "vue-router";
import NavBar from "./components/common/NavBar.vue";
import ContactSection from "./components/common/ContactSection.vue";
import SiteFooter from "./components/common/SiteFooter.vue";
</script>

<template>
  <v-app>
    <NavBar />

    <!-- RouterView swaps out HomeView, RaisersView, etc. -->
    <v-main>
      <RouterView />
    </v-main>

    <!-- Global Footer Elements -->
    <ContactSection />
    <SiteFooter />
  </v-app>
</template>

<style>
/* Import the Inter font family */
@import url("https://fonts.googleapis.com/css2?family=Inter:wght@300;400;500;600;700;800&display=swap");

/* Force both the body and Vuetify's core application wrapper to use Inter */
body,
.v-application {
  font-family: "Inter", sans-serif !important;
}

/* Ensure headings inherit the font */
.v-application .text-h1,
.v-application .text-h2,
.v-application .text-h3,
.v-application .text-h4,
.v-application .text-h5,
.v-application .text-h6 {
  font-family: "Inter", sans-serif !important;
}
</style>
