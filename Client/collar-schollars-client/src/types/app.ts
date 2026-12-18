export type AppRole = "master" | "raiser" | "sitter" | "member";
export type RaiserCardCategory = "current" | "alumni";
export type SittingRequestStatus = "pending" | "accepted" | "declined" | "canceled";
export type SitterFeedbackStatus = "draft" | "submitted" | "approved";

export interface Profile {
  user_id: string;
  email: string;
  display_name: string;
  role: AppRole;
}

export interface MemberAccount extends Profile {
  created_at: string;
  last_visited_at: string | null;
  archived_at: string | null;
  archive_reason: "manual" | "inactive" | null;
  archive_exempt_until: string | null;
}

export interface PortalSection {
  id: string;
  slug: string;
  title: string;
  summary: string;
  body: string;
  visibility_roles: AppRole[];
  sort_order: number;
  published: boolean;
}

export interface PortalLink {
  id: string;
  section_id: string;
  title: string;
  url: string;
  description: string;
  sort_order: number;
}

export interface RaiserCardRecord {
  id: string;
  legacy_key: string | null;
  raiser_user_id: string | null;
  raisers_name: string;
  dog_name: string;
  date_label: string;
  bio: string;
  photo_path: string | null;
  instagram_url: string | null;
  facebook_url: string | null;
  category: RaiserCardCategory;
  sort_order: number;
  published: boolean;
}

export interface RaiserCard extends RaiserCardRecord {
  imageSrc: string;
  raiser_user_ids: string[];
}

export interface AvailabilityBlock {
  id: string;
  dog_id: string;
  raiser_user_id: string;
  dog_name: string;
  starts_at: string;
  ends_at: string;
  high_priority: boolean;
  active: boolean;
  created_at: string;
}

export interface SittingRequest {
  id: string;
  block_id: string;
  sitter_user_id: string;
  request_start_at: string;
  request_end_at: string;
  status: SittingRequestStatus;
  created_at: string;
  decided_at: string | null;
  canceled_at: string | null;
  cancellation_reason: "not_held" | null;
  feedback_status: SitterFeedbackStatus | null;
  decided_by: string | null;
  canceled_by: string | null;
}

export interface RaiserContact {
  user_id: string;
  name: string;
  email: string;
  phone: string;
}

export interface RequestWithDetails extends SittingRequest {
  dog_name: string;
  dog_id: string;
  raiser_user_id: string;
  raiser_name: string;
  raiser_user_ids: string[];
  raiser_names: string;
  sitter_name: string;
  actual_start_at: string | null;
  actual_end_at: string | null;
  completed_at: string | null;
  completed_by: string | null;
  decided_by_name: string | null;
  completed_by_name: string | null;
  canceled_by_name: string | null;
  sitter_email: string | null;
  sitter_phone: string | null;
  raiser_contacts: RaiserContact[];
}

export interface Dog {
  id: string;
  name: string;
  active: boolean;
}

export interface ManagedDog extends Dog {
  raiser_user_ids: string[];
}

export interface SitterFeedback {
  id: string;
  request_id: string | null;
  dog_id: string;
  dog_name: string;
  sitter_user_id: string;
  sitter_name: string;
  sitting_date: string;
  volunteer_hours: number;
  adjustment_notes: string;
  children_pets_notes: string;
  grooming_notes: string;
  greeting_notes: string;
  public_confidence_notes: string;
  doorway_behavior: string[];
  furniture_notes: string;
  bathroom_notes: string;
  biggest_issue: string;
  overall_behavior: string;
  additional_comments: string;
  submitted_at: string | null;
  feedback_status: SitterFeedbackStatus;
  actual_start_at: string;
  actual_end_at: string;
  submitted_start_at: string | null;
  submitted_end_at: string | null;
  raiser_adjustment_reason: string | null;
  raiser_adjusted_at: string | null;
  raiser_adjusted_by_name: string | null;
  approved_at: string | null;
  approved_by_name: string | null;
  created_at: string;
  updated_at: string;
  sitter_email: string | null;
  sitter_phone: string | null;
}

export interface OpenInterval {
  block: AvailabilityBlock;
  startsAt: string;
  endsAt: string;
}

export interface ReservedInterval {
  block_id: string;
  request_start_at: string;
  request_end_at: string;
}
