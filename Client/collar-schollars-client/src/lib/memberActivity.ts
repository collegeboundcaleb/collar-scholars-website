import { watch } from "vue";
import { authUser } from "@/lib/auth";
import { requireSupabase } from "@/lib/supabase";

const ACTIVITY_WRITE_INTERVAL_MS = 15 * 60 * 1000;
const RETRY_DELAY_MS = 5 * 60 * 1000;

let activeUserId: string | null = null;
let lastActivityAttemptAt = 0;
let activityRequest: Promise<void> | null = null;

async function recordMemberActivity() {
  const userId = authUser.value?.id ?? null;
  if (!userId || document.visibilityState !== "visible") return;
  if (activeUserId !== userId) {
    activeUserId = userId;
    lastActivityAttemptAt = 0;
  }
  if (
    activityRequest ||
    Date.now() - lastActivityAttemptAt < ACTIVITY_WRITE_INTERVAL_MS
  ) {
    return;
  }

  lastActivityAttemptAt = Date.now();
  activityRequest = (async () => {
    try {
      const { error } = await requireSupabase().rpc("record_member_activity");
      if (error) throw error;
    } catch (error) {
      lastActivityAttemptAt = Date.now() - RETRY_DELAY_MS;
      console.error("Could not record member activity.", error);
    } finally {
      activityRequest = null;
    }
  })();

  await activityRequest;
}

function handleUserActivity() {
  void recordMemberActivity();
}

export function startMemberActivityTracking() {
  const stopWatching = watch(
    () => authUser.value?.id ?? null,
    (userId) => {
      activeUserId = userId;
      lastActivityAttemptAt = 0;
      if (userId) void recordMemberActivity();
    },
    { immediate: true },
  );

  document.addEventListener("pointerdown", handleUserActivity, { passive: true });
  document.addEventListener("keydown", handleUserActivity);
  document.addEventListener("input", handleUserActivity);
  document.addEventListener("visibilitychange", handleUserActivity);

  return () => {
    stopWatching();
    document.removeEventListener("pointerdown", handleUserActivity);
    document.removeEventListener("keydown", handleUserActivity);
    document.removeEventListener("input", handleUserActivity);
    document.removeEventListener("visibilitychange", handleUserActivity);
  };
}
