import { requireSupabase } from "@/lib/supabase";
import type { SitterFeedback } from "@/types/app";

export interface SitterFeedbackDraftInput {
  feedbackId: string | null;
  requestId: string | null;
  dogId: string;
  sitterName: string;
  actualStartAt: string;
  actualEndAt: string;
  adjustmentNotes: string;
  childrenPetsNotes: string;
  groomingNotes: string;
  greetingNotes: string;
  publicConfidenceNotes: string;
  doorwayBehavior: string[];
  furnitureNotes: string;
  bathroomNotes: string;
  biggestIssue: string;
  overallBehavior: string;
  additionalComments: string;
}

export interface SitterFeedbackApprovalInput {
  feedbackId: string;
  actualStartAt: string;
  actualEndAt: string;
  adjustmentReason?: string;
}

export async function listSitterFeedback(dogId?: string): Promise<SitterFeedback[]> {
  const { data, error } = await requireSupabase().rpc("list_sitter_feedback", {
    p_dog_id: dogId ?? null,
  });
  if (error) throw error;
  return data as SitterFeedback[];
}

export async function saveSitterFeedbackDraft(
  input: SitterFeedbackDraftInput,
): Promise<string> {
  const { data, error } = await requireSupabase().rpc("save_sitter_feedback_draft", {
    p_feedback_id: input.feedbackId,
    p_request_id: input.requestId,
    p_dog_id: input.dogId,
    p_sitter_name: input.sitterName.trim(),
    p_actual_start_at: input.actualStartAt,
    p_actual_end_at: input.actualEndAt,
    p_adjustment_notes: input.adjustmentNotes.trim(),
    p_children_pets_notes: input.childrenPetsNotes.trim(),
    p_grooming_notes: input.groomingNotes.trim(),
    p_greeting_notes: input.greetingNotes.trim(),
    p_public_confidence_notes: input.publicConfidenceNotes.trim(),
    p_doorway_behavior: input.doorwayBehavior,
    p_furniture_notes: input.furnitureNotes.trim(),
    p_bathroom_notes: input.bathroomNotes.trim(),
    p_biggest_issue: input.biggestIssue.trim(),
    p_overall_behavior: input.overallBehavior.trim(),
    p_additional_comments: input.additionalComments.trim(),
  });
  if (error) throw error;
  return data as string;
}

export async function submitSitterFeedbackDraft(feedbackId: string) {
  const { error } = await requireSupabase().rpc("submit_sitter_feedback_draft", {
    p_feedback_id: feedbackId,
  });
  if (error) throw error;
}

export async function discardSitterFeedbackDraft(feedbackId: string) {
  const { error } = await requireSupabase().rpc("delete_sitter_feedback_draft", {
    p_feedback_id: feedbackId,
  });
  if (error) throw error;
}

export async function approveSitterFeedback(input: SitterFeedbackApprovalInput) {
  const { error } = await requireSupabase().rpc("approve_sitter_feedback", {
    p_feedback_id: input.feedbackId,
    p_actual_start_at: input.actualStartAt,
    p_actual_end_at: input.actualEndAt,
    p_adjustment_reason: input.adjustmentReason?.trim() || null,
  });
  if (error) throw error;
}

export async function updateSitterFeedbackTimeMaster(
  input: Pick<SitterFeedbackApprovalInput, "feedbackId" | "actualStartAt" | "actualEndAt">,
) {
  const { error } = await requireSupabase().rpc("update_sitter_feedback_time_master", {
    p_feedback_id: input.feedbackId,
    p_actual_start_at: input.actualStartAt,
    p_actual_end_at: input.actualEndAt,
  });
  if (error) throw error;
}
