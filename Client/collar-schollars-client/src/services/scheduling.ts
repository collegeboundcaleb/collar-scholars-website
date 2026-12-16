import type {
  AvailabilityBlock,
  OpenInterval,
  RequestWithDetails,
  ReservedInterval,
  SittingRequestStatus,
} from "@/types/app";
import { requireSupabase } from "@/lib/supabase";

const blockColumns =
  "id,dog_id,raiser_user_id,dog_name,starts_at,ends_at,high_priority,active,created_at";

export async function listAvailabilityBlocks() {
  const { data, error } = await requireSupabase()
    .from("availability_blocks")
    .select(blockColumns)
    .eq("active", true)
    .gt("ends_at", new Date().toISOString())
    .order("starts_at");

  if (error) throw error;
  return data as AvailabilityBlock[];
}

export async function listSittingRequests() {
  const { data, error } = await requireSupabase().rpc("get_sitting_requests");
  if (error) throw error;
  return data as RequestWithDetails[];
}

export async function listReservedIntervals() {
  const { data, error } = await requireSupabase().rpc("get_active_sitting_reservations");
  if (error) throw error;
  return data as ReservedInterval[];
}

export async function createAvailabilityBlock(input: {
  dogId: string;
  startsAt: string;
  endsAt: string;
  highPriority: boolean;
}) {
  const { error } = await requireSupabase().rpc("create_availability_block", {
    p_dog_id: input.dogId,
    p_starts_at: input.startsAt,
    p_ends_at: input.endsAt,
    p_high_priority: input.highPriority,
  });
  if (error) throw error;
}

export async function createRecurringAvailabilityBlocks(input: {
  dogId: string;
  occurrences: Array<{ startsAt: string; endsAt: string }>;
  highPriority: boolean;
}) {
  const { error } = await requireSupabase().rpc("create_recurring_availability_blocks", {
    p_dog_id: input.dogId,
    p_occurrences: input.occurrences.map((occurrence) => ({
      starts_at: occurrence.startsAt,
      ends_at: occurrence.endsAt,
    })),
    p_high_priority: input.highPriority,
  });
  if (error?.code === "23P01") {
    throw new Error(
      "One or more dates overlap existing availability for this dog. No dates were added.",
    );
  }
  if (error) throw error;
}

export async function updateAvailabilityBlock(
  blockId: string,
  input: { startsAt: string; endsAt: string; highPriority: boolean },
) {
  const { error } = await requireSupabase().rpc("update_availability_block", {
    p_block_id: blockId,
    p_starts_at: input.startsAt,
    p_ends_at: input.endsAt,
    p_high_priority: input.highPriority,
  });
  if (error) throw error;
}

export async function deleteAvailabilityBlock(blockId: string) {
  const { error } = await requireSupabase().rpc("delete_availability_block", {
    p_block_id: blockId,
  });
  if (error) throw error;
}

export async function createSittingRequest(input: {
  blockId: string;
  startsAt: string;
  endsAt: string;
}) {
  const { data, error } = await requireSupabase().rpc("create_sitting_request", {
    p_block_id: input.blockId,
    p_request_start_at: input.startsAt,
    p_request_end_at: input.endsAt,
  });
  if (error) throw error;
  return data as string;
}

export async function decideSittingRequest(requestId: string, decision: "accepted" | "declined") {
  const { error } = await requireSupabase().rpc("decide_sitting_request", {
    p_request_id: requestId,
    p_decision: decision,
  });
  if (error) throw error;
}

export async function cancelSittingRequest(requestId: string) {
  const { error } = await requireSupabase().rpc("cancel_sitting_request", {
    p_request_id: requestId,
  });
  if (error) throw error;
}

export async function removeAcceptedSitting(requestId: string) {
  const { error } = await requireSupabase().rpc("remove_accepted_sitting", {
    p_request_id: requestId,
  });
  if (error) throw error;
}

export async function completeSittingRequest(
  requestId: string,
  actualStartAt: string,
  actualEndAt: string,
) {
  const { error } = await requireSupabase().rpc("complete_sitting_request", {
    p_request_id: requestId,
    p_actual_start_at: actualStartAt,
    p_actual_end_at: actualEndAt,
  });
  if (error) throw error;
}

export function getOpenIntervals(
  blocks: AvailabilityBlock[],
  reservations: ReservedInterval[],
): OpenInterval[] {
  const intervals: OpenInterval[] = [];

  for (const block of blocks) {
    if (!block.active) continue;

    const blockReservations = reservations
      .filter((reservation) => reservation.block_id === block.id)
      .sort((a, b) => a.request_start_at.localeCompare(b.request_start_at));
    let cursor = Math.max(new Date(block.starts_at).getTime(), Date.now());
    const blockEnd = new Date(block.ends_at).getTime();

    for (const reservation of blockReservations) {
      const requestStart = new Date(reservation.request_start_at).getTime();
      const requestEnd = new Date(reservation.request_end_at).getTime();
      if (requestStart > cursor) {
        intervals.push({
          block,
          startsAt: new Date(cursor).toISOString(),
          endsAt: new Date(requestStart).toISOString(),
        });
      }
      cursor = Math.max(cursor, requestEnd);
    }

    if (cursor < blockEnd) {
      intervals.push({
        block,
        startsAt: new Date(cursor).toISOString(),
        endsAt: block.ends_at,
      });
    }
  }

  return intervals;
}

export function isActiveRequest(status: SittingRequestStatus) {
  return status === "pending" || status === "accepted";
}
