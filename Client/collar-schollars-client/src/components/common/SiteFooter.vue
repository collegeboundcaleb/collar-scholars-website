<template>
  <v-footer class="d-flex flex-column bg-transparent pa-6" style="border-top: 1px solid var(--color-border);">
    <div class="d-flex justify-between align-center px-4 py-2" style="gap: 12px;">
      <div class="d-flex gap-3">
        <v-btn variant="text" to="/">About</v-btn>
        <v-btn variant="text" to="/involved">Get Involved</v-btn>
        <v-btn variant="text" to="/events">Events</v-btn>
      </div>

      <div class="d-flex gap-3">
        <v-btn variant="text" to="/raisers">Raisers</v-btn>
        <v-btn variant="text" to="/support" style="background: var(--color-cta); color:#111; border-radius:999px; padding:6px 12px;">Support</v-btn>
      </div>
    </div>

    <div class="d-flex justify-center mt-4" style="font-size:12px; color:rgba(15,23,36,0.6);">
      © {{ new Date().getFullYear() }} Collar Scholars — Building community through companionship
    </div>
  </v-footer>
</template>