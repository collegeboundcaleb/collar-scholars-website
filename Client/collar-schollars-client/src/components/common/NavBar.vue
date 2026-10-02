<script setup lang="ts">
import { ref } from "vue";
// 1. Import the logo explicitly
import logoImg from "../../assets/images/logo.png";

const drawer = ref(false);
const links = [
  { title: "About Us", to: "/" },
  { title: "Get Involved", to: "/involved" },
  { title: "Events", to: "/events" },
  { title: "Raisers", to: "/raisers" },
  { title: "Support", to: "/support" },
];

// expose logo size CSS variable for consumers who want to tweak it
const logoSize = '96px';
</script>

<template>
  <v-app-bar app color="transparent" elevation="0" height="88" style="backdrop-filter: blur(6px); background-color: rgba(255,255,255,0.75); border-bottom: 1px solid var(--color-border);">
    <div style="width: 100%; display: flex; align-items: center; padding: 0 20px;">
      <router-link to="/" style="display:flex; align-items:center; gap:12px; text-decoration:none;">
        <v-img :src="logoImg" :style="{ width: logoSize, height: logoSize }" class="rounded" contain></v-img>
        <div style="font-weight:700; color:#1c517d; font-size:1.15rem">Collar Scholars</div>
      </router-link>

      <v-spacer></v-spacer>

      <div class="d-none d-md-flex">
        <v-btn
          v-for="link in links"
          :key="link.title"
          :to="link.to"
          variant="text"
          class="mx-1 text-capitalize font-weight-medium"
          :style="link.title === 'Support' ? `background-color: var(--color-cta); color: #111; border-radius: 999px; padding: 8px 14px;` : ''"
        >
          {{ link.title }}
        </v-btn>
        <v-btn
          to="/portal"
          variant="flat"
          class="portal-nav-button mx-2 text-capitalize font-weight-bold"
          style="background-color: #003b5c; color: #fff; border: 2px solid #fdbb30; border-radius: 999px; padding: 0 18px;"
        >
          Portal
        </v-btn>
      </div>

      <v-app-bar-nav-icon class="d-flex d-md-none" @click="drawer = !drawer"></v-app-bar-nav-icon>
    </div>
  </v-app-bar>

  <!-- Mobile Navigation Drawer... -->
</template>