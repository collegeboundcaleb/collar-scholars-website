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
</script>

<template>
  <v-app-bar app color="white" elevation="2" height="90">
    
    <!-- Replaced <v-container> with a raw HTML div forced to 100% width -->
    <div style="width: 100%; display: flex; align-items: center; padding: 0 24px;">
      
      <!-- 2. Bind the imported variable using :src -->
      <v-img :src="logoImg" max-height="60" max-width="60" class="mr-4 rounded"></v-img>

      <v-app-bar-title class="text-h5 font-weight-bold" style="color: #003366">
        Collar Scholars
      </v-app-bar-title>
      
      <v-spacer></v-spacer>

      <!-- Rest of your desktop links... -->
      <div class="d-none d-md-flex">
        <v-btn
          v-for="link in links"
          :key="link.title"
          :to="link.to"
          variant="text"
          class="mx-1 text-capitalize font-weight-medium"
          :color="link.title === 'Support' ? '#FFD166' : 'default'"
          :style="
            link.title === 'Support' ? 'background-color: #FFD166; color: #222;' : ''
          "
        >
          {{ link.title }}
        </v-btn>
      </div>

      <v-app-bar-nav-icon
        class="d-flex d-md-none"
        @click="drawer = !drawer"
      ></v-app-bar-nav-icon>
      
    </div>
  </v-app-bar>

  <!-- Mobile Navigation Drawer... -->
</template>