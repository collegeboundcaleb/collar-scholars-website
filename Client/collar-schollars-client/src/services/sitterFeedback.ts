import { requireSupabase } from "@/lib/supabase";
import type { SitterFeedback } from "@/types/app";

export interface SitterFeedbackInput {
  requestId: string;
  sitterName: string;
  volunteerHours: number;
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

export interface SitterFeedbackSittingDetails {
  feedbackId: string;
  sittingDate: string;
  volunteerHours: number;
}

export async function listSitterFeedback(dogId?: string): Promise<SitterFeedback[]> {
  const { data, error } = await requireSupabase().rpc("list_sitter_feedback", {
    p_dog_id: dogId ?? null,
  });
  if (error) throw error;
  return data as SitterFeedback[];
}

export async function updateSitterFeedbackSittingDetails(
  input: SitterFeedbackSittingDetails,
) {
  const { error } = await requireSupabase().rpc("update_sitter_feedback_sitting_details", {
    p_feedback_id: input.feedbackId,
    p_sitting_date: input.sittingDate,
    p_volunteer_hours: input.volunteerHours,
  });
  if (error) throw error;
}

export async function listMyFeedbackRequestIds(userId: string): Promise<Set<string>> {
  const { data, error } = await requireSupabase()
    .from("sitter_feedback")
    .select("request_id")
    .eq("sitter_user_id", userId);
  if (error) throw error;
  return new Set(data.map((row) => row.request_id));
}

export async function submitSitterFeedback(input: SitterFeedbackInput) {
  const { data, error } = await requireSupabase().rpc("submit_sitter_feedback", {
    p_request_id: input.requestId,
    p_sitter_name: input.sitterName.trim(),
    p_volunteer_hours: input.volunteerHours,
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
