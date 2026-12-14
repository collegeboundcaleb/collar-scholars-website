<script setup lang="ts">
import { authProfile, authProfileError, authUser, signOut } from "@/lib/auth";
import { ref } from "vue";

const errorMessage = ref("");

async function handleSignOut() {
  errorMessage.value = "";
  try {
    await signOut();
  } catch (error) {
    errorMessage.value = error instanceof Error ? error.message : "Could not sign out.";
  }
}
</script>

<template>
  <main class="access-page">
    <section class="access-card">
      <p class="eyebrow">Account access</p>
      <h1>This page isn’t available for your role</h1>
      <p>
        This protected page requires an authorized account role. The Sitter Sheet is available
        to Raisers, Sitters, and Masters; General Members can view public pages.
      </p>
      <p v-if="authProfile">Your account currently has the {{ authProfile.role }} role.</p>
      <p v-else-if="authUser">
        Your account role could not be loaded. Contact an officer if this continues.
      </p>
      <p v-if="authProfileError" class="error-copy">{{ authProfileError }}</p>
      <p v-if="errorMessage" class="error-copy">{{ errorMessage }}</p>
      <div class="access-actions">
        <v-btn to="/" variant="outlined" rounded="pill">Back to home</v-btn>
        <v-btn v-if="authUser" color="primary" rounded="pill" @click="handleSignOut">
          Sign out
        </v-btn>
        <v-btn v-else to="/login" color="primary" rounded="pill">Sign in</v-btn>
      </div>
    </section>
  </main>
</template>

<style scoped>
.access-page {
  display: grid;
  min-height: 68vh;
  place-items: center;
  padding: 40px 20px;
}

.access-card {
  width: min(100%, 580px);
  padding: clamp(26px, 6vw, 44px);
  border: 1px solid var(--color-border);
  border-radius: 22px;
  background: #fff;
  box-shadow: var(--color-shadow);
}

.eyebrow {
  color: var(--color-accent);
  font-size: 0.78rem;
  font-weight: 750;
  letter-spacing: 0.12em;
  text-transform: uppercase;
}

h1 {
  margin: 12px 0;
  color: var(--color-heading);
  font-size: clamp(1.9rem, 5vw, 2.6rem);
  font-weight: 800;
  letter-spacing: -0.045em;
  line-height: 1.12;
}

p {
  color: var(--color-muted);
  line-height: 1.7;
}

.error-copy {
  color: #b42318;
}

.access-actions {
  display: flex;
  flex-wrap: wrap;
  gap: 12px;
  margin-top: 24px;
}
</style>
