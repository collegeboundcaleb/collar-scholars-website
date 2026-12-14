import { computed, ref } from "vue";
import type { User } from "@supabase/supabase-js";
import type { AppRole, Profile } from "@/types/app";
import { isSupabaseConfigured, requireSupabase } from "@/lib/supabase";

const user = ref<User | null>(null);
const profile = ref<Profile | null>(null);
const loading = ref(true);
const profileError = ref<string | null>(null);
let initialization: Promise<void> | null = null;
let authListenerRegistered = false;

async function loadProfile(userId: string | null) {
  profileError.value = null;
  if (!userId) {
    profile.value = null;
    return;
  }

  const client = requireSupabase();
  const { data, error } = await client
    .from("profiles")
    .select("user_id,email,display_name,phone,role")
    .eq("user_id", userId)
    .maybeSingle();

  if (error) {
    profile.value = null;
    profileError.value = error.message;
    throw error;
  }
  if (!data) {
    profile.value = null;
    profileError.value = "Your account profile has not been created yet. Contact an officer.";
    return;
  }

  profile.value = data as Profile;
}

export async function initializeAuth() {
  if (initialization) return initialization;

  initialization = (async () => {
    loading.value = true;
    if (!isSupabaseConfigured) {
      loading.value = false;
      return;
    }

    const client = requireSupabase();
    const { data, error } = await client.auth.getSession();
    if (error) throw error;
    user.value = data.session?.user ?? null;
    try {
      await loadProfile(user.value?.id ?? null);
    } finally {
      loading.value = false;
    }

    if (!authListenerRegistered) {
      client.auth.onAuthStateChange((_event, session) => {
        user.value = session?.user ?? null;
        loading.value = true;
        void loadProfile(user.value?.id ?? null)
          .catch((error: unknown) => {
            profileError.value =
              error instanceof Error ? error.message : "Could not load your account profile.";
          })
          .finally(() => {
            loading.value = false;
          });
      });
      authListenerRegistered = true;
    }
  })().catch((error: unknown) => {
    initialization = null;
    loading.value = false;
    throw error;
  });

  return initialization;
}

export async function refreshProfile() {
  await loadProfile(user.value?.id ?? null);
}

export async function signOut() {
  const { error } = await requireSupabase().auth.signOut();
  if (error) throw error;
}

export const authUser = computed(() => user.value);
export const authProfile = computed(() => profile.value);
export const authLoading = computed(() => loading.value);
export const authProfileError = computed(() => profileError.value);
export const authRole = computed<AppRole | null>(() => profile.value?.role ?? null);
