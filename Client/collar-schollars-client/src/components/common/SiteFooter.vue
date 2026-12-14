<template>
  <v-footer class="site-footer d-flex flex-column pa-6">
    <div class="footer-content d-flex flex-wrap justify-space-between align-center px-4 py-2">
      <nav class="footer-links d-flex flex-wrap" aria-label="Footer navigation">
        <v-btn variant="text" to="/">About</v-btn>
        <v-btn variant="text" to="/involved">Get Involved</v-btn>
        <v-btn variant="text" to="/events">Events</v-btn>
        <v-btn variant="text" to="/raisers">Raisers</v-btn>
        <v-btn variant="text" to="/support" class="footer-support">Support</v-btn>
      </nav>
    </div>

    <div class="footer-note d-flex justify-center mt-4">
      © {{ new Date().getFullYear() }} Collar Scholars · Building community through companionship
    </div>
  </v-footer>
</template>

<style scoped>
.site-footer {
  border-top: 1px solid var(--color-border);
  color: var(--color-muted);
  background: #fff;
}

.footer-content {
  width: min(100%, 1120px);
  margin: 0 auto;
  gap: 12px;
}

.footer-links {
  justify-content: center;
  gap: 4px;
}

.footer-links :deep(.v-btn) {
  color: var(--color-heading);
  font-weight: 600;
}

.footer-support {
  border-radius: 999px;
  background: var(--color-cta);
}

.footer-support:hover {
  background: var(--color-cta-hover);
}

.footer-note {
  color: var(--color-muted);
  font-size: 0.82rem;
  text-align: center;
}

@media (max-width: 600px) {
  .footer-content {
    justify-content: center !important;
    padding: 0 !important;
  }

  .footer-links {
    gap: 0;
  }
}
</style>