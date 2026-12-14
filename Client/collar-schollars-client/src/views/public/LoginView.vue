<script setup lang="ts">
import { computed, ref, watch } from "vue";
import { useRoute, useRouter } from "vue-router";
import { refreshProfile } from "@/lib/auth";
import { isSupabaseConfigured, requireSupabase } from "@/lib/supabase";
import UsPhoneField from "@/components/common/UsPhoneField.vue";
import { isValidUsPhone } from "@/lib/usPhone";

type AuthMode = "sign-in" | "sign-up" | "reset" | "update";

const route = useRoute();
const router = useRouter();
const email = ref("");
const password = ref("");
const displayName = ref("");
const phone = ref("");
const busy = ref(false);
const errorMessage = ref("");
const successMessage = ref("");

function routeMode(): AuthMode {
  const mode = route.query.mode;
  return mode === "update" ? "update" : mode === "reset" ? "reset" : "sign-in";
}

const mode = ref<AuthMode>(routeMode());
const isSignUp = computed(() => mode.value === "sign-up");
const isReset = computed(() => mode.value === "reset");
const isUpdate = computed(() => mode.value === "update");
const title = computed(() => {
  if (isSignUp.value) return "Create your account";
  if (isReset.value) return "Reset your password";
  if (isUpdate.value) return "Choose a new password";
  return "Welcome back";
});

watch(
  () => route.query.mode,
  () => {
    mode.value = routeMode();
    errorMessage.value = "";
    successMessage.value = "";
  },
);

function setMode(nextMode: AuthMode) {
  mode.value = nextMode;
  errorMessage.value = "";
  successMessage.value = "";
  void router.replace({
    path: "/login",
    query: nextMode === "update" ? { mode: "update" } : {},
  });
}

function postLoginRedirect() {
  const redirect = typeof route.query.redirect === "string" ? route.query.redirect : "/portal";
  return redirect.startsWith("/") && !redirect.startsWith("//") && !redirect.includes("\\")
    ? redirect
    : "/";
}

async function submit() {
  errorMessage.value = "";
  successMessage.value = "";
  busy.value = true;

  try {
    const client = requireSupabase();
    if (isSignUp.value) {
      if (!isValidUsPhone(phone.value)) {
        throw new Error("Enter a 10-digit U.S. phone number in the displayed format.");
      }
      const { data, error } = await client.auth.signUp({
        email: email.value.trim(),
        password: password.value,
        options: {
          data: {
            display_name: displayName.value.trim(),
            phone: phone.value.trim(),
          },
          emailRedirectTo: `${window.location.origin}/login`,
        },
      });
      if (error) throw error;

      if (!data.session) {
        successMessage.value =
          "Check your email to verify your account. New accounts start as General Members; an officer can assign additional access.";
        return;
      }

      await refreshProfile();
      await router.replace("/portal");
      return;
    }

    if (isReset.value) {
      const { error } = await client.auth.resetPasswordForEmail(email.value.trim(), {
        redirectTo: `${window.location.origin}/login?mode=update`,
      });
      if (error) throw error;
      successMessage.value = "If that address has an account, a password reset link is on its way.";
      return;
    }

    if (isUpdate.value) {
      const { error } = await client.auth.updateUser({ password: password.value });
      if (error) throw error;
      password.value = "";
      setMode("sign-in");
      successMessage.value = "Your password has been updated. You can now sign in.";
      return;
    }

    const { error } = await client.auth.signInWithPassword({
      email: email.value.trim(),
      password: password.value,
    });
    if (error) throw error;

    await refreshProfile();

    await router.replace(postLoginRedirect());
  } catch (error) {
    errorMessage.value =
      error instanceof Error ? error.message : "Something went wrong. Please try again.";
  } finally {
    busy.value = false;
  }
}

async function signInWithGoogle() {
  errorMessage.value = "";
  busy.value = true;

  try {
    const { error } = await requireSupabase().auth.signInWithOAuth({
      provider: "google",
      options: {
        redirectTo: `${window.location.origin}${postLoginRedirect()}`,
      },
    });
    if (error) throw error;
  } catch (error) {
    errorMessage.value =
      error instanceof Error ? error.message : "Could not start Google sign-in.";
    busy.value = false;
  }
}
</script>

<template>
  <main class="auth-page">
    <v-card class="auth-card" elevation="0">
      <p class="eyebrow">Collar Scholars</p>
      <h1>{{ title }}</h1>
      <p class="auth-description">
        Sign in to manage sitting schedules, request a shift, or review your account.
      </p>

      <v-alert v-if="!isSupabaseConfigured" type="warning" variant="tonal" class="mb-5">
        Authentication is not connected yet. Add your Supabase URL and publishable key to
        <code>.env.local</code>, then restart the dev server.
      </v-alert>
      <v-alert v-if="errorMessage" type="error" variant="tonal" class="mb-5">
        {{ errorMessage }}
      </v-alert>
      <v-alert v-if="successMessage" type="success" variant="tonal" class="mb-5">
        {{ successMessage }}
      </v-alert>

      <form class="auth-form" @submit.prevent="submit">
        <v-text-field
          v-if="isSignUp"
          v-model="displayName"
          label="Name"
          autocomplete="name"
          required
          variant="outlined"
        />
        <UsPhoneField
          v-if="isSignUp"
          v-model="phone"
          hint="Enter 10 U.S. digits only; country codes are not accepted. The number is shared with members involved in sitting requests."
        />
        <v-text-field
          v-if="!isUpdate"
          v-model="email"
          label="Email"
          type="email"
          autocomplete="email"
          required
          variant="outlined"
        />
        <v-text-field
          v-if="!isReset"
          v-model="password"
          :label="isUpdate ? 'New password' : 'Password'"
          :autocomplete="isSignUp ? 'new-password' : 'current-password'"
          :minlength="8"
          :required="!isReset"
          type="password"
          variant="outlined"
        />
        <v-btn
          type="submit"
          color="primary"
          size="large"
          block
          :loading="busy"
          :disabled="busy || !isSupabaseConfigured"
        >
          {{ isSignUp ? "Create account" : isReset ? "Send reset link" : isUpdate ? "Update password" : "Sign in" }}
        </v-btn>
      </form>

      <template v-if="!isReset && !isUpdate">
        <div class="auth-divider"><span>or</span></div>
        <v-btn
          variant="outlined"
          size="large"
          block
          class="google-button"
          :loading="busy"
          :disabled="busy || !isSupabaseConfigured"
          @click="signInWithGoogle"
        >
          <v-icon start icon="mdi-google" />
          Continue with Google
        </v-btn>
      </template>

      <div v-if="!isUpdate" class="auth-actions">
        <button v-if="!isSignUp && !isReset" type="button" @click="setMode('reset')">
          Forgot password?
        </button>
        <button v-if="isSignUp || isReset" type="button" @click="setMode('sign-in')">
          Back to sign in
        </button>
        <button v-if="!isSignUp && !isReset" type="button" @click="setMode('sign-up')">
          Create a member account
        </button>
        <button v-if="isSignUp" type="button" @click="setMode('sign-in')">
          Already have an account? Sign in
        </button>
      </div>
    </v-card>
  </main>
</template>

<style scoped>
.auth-page {
  display: grid;
  min-height: min(760px, 85vh);
  place-items: center;
  padding: 48px 20px;
  background:
    radial-gradient(ellipse at 12% 10%, rgba(244, 201, 93, 0.18), transparent 25rem),
    var(--color-background);
}

.auth-card {
  width: min(100%, 470px);
  padding: clamp(26px, 6vw, 44px);
  border: 1px solid var(--color-border);
  border-radius: 22px;
  background: #fff;
  box-shadow: var(--color-shadow);
}

.eyebrow {
  margin-bottom: 10px;
  color: var(--color-accent);
  font-size: 0.78rem;
  font-weight: 750;
  letter-spacing: 0.12em;
  text-transform: uppercase;
}

h1 {
  color: var(--color-heading);
  font-size: clamp(2rem, 5vw, 2.5rem);
  font-weight: 800;
  letter-spacing: -0.05em;
  line-height: 1.1;
}

.auth-description {
  margin: 12px 0 24px;
  color: var(--color-muted);
  line-height: 1.65;
}

.auth-form {
  display: grid;
  gap: 8px;
}

.auth-actions {
  display: flex;
  flex-wrap: wrap;
  justify-content: space-between;
  gap: 12px;
  margin-top: 20px;
}

.auth-actions button {
  border: 0;
  background: transparent;
  padding: 4px 0;
  color: var(--color-accent);
  font-size: 0.9rem;
  font-weight: 650;
  text-align: left;
  cursor: pointer;
}

.auth-divider {
  display: flex;
  align-items: center;
  gap: 14px;
  margin: 18px 0;
  color: var(--color-muted);
  font-size: 0.85rem;
}

.auth-divider::before,
.auth-divider::after {
  height: 1px;
  flex: 1;
  background: var(--color-border);
  content: "";
}

.google-button {
  border-color: var(--color-border-hover);
  color: var(--color-heading);
  text-transform: none;
}
</style>
