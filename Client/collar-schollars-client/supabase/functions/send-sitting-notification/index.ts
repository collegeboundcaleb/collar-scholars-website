import { createClient } from "jsr:@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

type EventName =
  | "request_created"
  | "request_decided"
  | "request_canceled"
  | "request_completed"
  | "sitter_feedback_submitted";
type RequestRecord = {
  id: string;
  status: "pending" | "accepted" | "declined" | "canceled";
  sitter_user_id: string;
  request_start_at: string;
  request_end_at: string;
  decided_by: string | null;
  canceled_by: string | null;
  completed_by: string | null;
  actual_start_at: string | null;
  actual_end_at: string | null;
  block_id: string;
};
type BlockRecord = {
  dog_name: string;
  dog_id: string;
  raiser_user_id: string;
};
type ProfileRecord = {
  email: string;
  display_name: string;
  phone: string;
};
type FeedbackRecord = {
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
};

function jsonResponse(status: number, body: Record<string, unknown>) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

function escapeHtml(value: string) {
  return value.replace(/[&<>"']/g, (character) => {
    const replacements: Record<string, string> = {
      "&": "&amp;",
      "<": "&lt;",
      ">": "&gt;",
      '"': "&quot;",
      "'": "&#39;",
    };
    return replacements[character] ?? character;
  });
}

function formatTimeRange(start: string, end: string) {
  const dateOptions: Intl.DateTimeFormatOptions = {
    weekday: "long",
    month: "long",
    day: "numeric",
    timeZone: "America/Chicago",
  };
  const timeOptions: Intl.DateTimeFormatOptions = {
    hour: "numeric",
    minute: "2-digit",
    timeZone: "America/Chicago",
  };
  const startDate = new Date(start);
  const endDate = new Date(end);
  const date = new Intl.DateTimeFormat("en-US", dateOptions).format(startDate);
  const startTime = new Intl.DateTimeFormat("en-US", timeOptions).format(startDate);
  const endTime = new Intl.DateTimeFormat("en-US", timeOptions).format(endDate);
  return `${date}, ${startTime}–${endTime}`;
}

async function sendEmail(
  apiKey: string,
  from: string,
  recipient: ProfileRecord,
  subject: string,
  title: string,
  details: string,
) {
  const recipientName = escapeHtml(recipient.display_name || "there");
  const safeTitle = escapeHtml(title);
  const safeDetails = escapeHtml(details);
  const response = await fetch("https://api.resend.com/emails", {
    method: "POST",
    headers: {
      Authorization: `Bearer ${apiKey}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      from,
      to: [recipient.email],
      subject,
      html: `<div style="font-family:Arial,sans-serif;max-width:560px;margin:0 auto;color:#142b45"><p>Hi ${recipientName},</p><h1 style="font-size:22px">${safeTitle}</h1><p>${safeDetails.replace(/\n/g, "<br>")}</p><p>Sign in to Collar Scholars to view the request and its current status.</p></div>`,
      text: `Hi ${recipient.display_name || "there"},\n\n${title}\n\n${details}\n\nSign in to Collar Scholars to view the request and its current status.`,
    }),
  });
  if (!response.ok) {
    const responseText = await response.text();
    throw new Error(`Email provider returned ${response.status}: ${responseText}`);
  }
}

Deno.serve(async (request) => {
  if (request.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (request.method !== "POST") {
    return jsonResponse(405, { error: "Method not allowed" });
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  const resendApiKey = Deno.env.get("RESEND_API_KEY");
  const emailFrom = Deno.env.get("EMAIL_FROM");
  if (!supabaseUrl || !anonKey || !serviceRoleKey || !resendApiKey || !emailFrom) {
    return jsonResponse(500, { error: "Email function is missing required server configuration." });
  }

  const authorization = request.headers.get("Authorization");
  if (!authorization) {
    return jsonResponse(401, { error: "Sign in before sending a notification." });
  }

  const userClient = createClient(supabaseUrl, anonKey, {
    global: { headers: { Authorization: authorization } },
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const { data: userData, error: userError } = await userClient.auth.getUser();
  if (userError || !userData.user) {
    return jsonResponse(401, { error: "Your session is invalid or expired." });
  }

  let event: EventName;
  let requestId: string;
  try {
    const body = await request.json() as { event?: EventName; requestId?: string };
    if (
      !body.requestId ||
      ![
        "request_created",
        "request_decided",
        "request_canceled",
        "request_completed",
        "sitter_feedback_submitted",
      ].includes(body.event ?? "")
    ) {
      return jsonResponse(400, { error: "Provide a valid event and requestId." });
    }
    event = body.event as EventName;
    requestId = body.requestId;
  } catch {
    return jsonResponse(400, { error: "The request body must be valid JSON." });
  }

  const admin = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const { data: sittingRequestData, error: requestError } = await admin
    .from("sitting_requests")
    .select("id,status,sitter_user_id,request_start_at,request_end_at,decided_by,canceled_by,completed_by,actual_start_at,actual_end_at,block_id")
    .eq("id", requestId)
    .maybeSingle();
  if (requestError) return jsonResponse(500, { error: "Could not load the sitting request." });
  if (!sittingRequestData) return jsonResponse(404, { error: "Sitting request not found." });
  const sittingRequest = sittingRequestData as RequestRecord;

  const { data: blockData, error: blockError } = await admin
    .from("availability_blocks")
    .select("dog_name,dog_id,raiser_user_id")
    .eq("id", sittingRequest.block_id)
    .maybeSingle();
  if (blockError) return jsonResponse(500, { error: "Could not load the availability block." });
  if (!blockData) return jsonResponse(404, { error: "Availability block not found." });
  const block = blockData as BlockRecord;
  const actorId = userData.user.id;
  let feedback: FeedbackRecord | null = null;
  if (event === "sitter_feedback_submitted") {
    if (sittingRequest.status !== "accepted" || sittingRequest.sitter_user_id !== actorId) {
      return jsonResponse(403, { error: "Only the sitter can send feedback for their accepted sitting." });
    }
    const { data: feedbackData, error: feedbackError } = await admin
      .from("sitter_feedback")
      .select("sitter_name,sitting_date,volunteer_hours,adjustment_notes,children_pets_notes,grooming_notes,greeting_notes,public_confidence_notes,doorway_behavior,furniture_notes,bathroom_notes,biggest_issue,overall_behavior,additional_comments")
      .eq("request_id", requestId)
      .maybeSingle();
    if (feedbackError) return jsonResponse(500, { error: "Could not load the submitted sitter feedback." });
    if (!feedbackData) return jsonResponse(404, { error: "Sitter feedback was not found." });
    feedback = feedbackData as FeedbackRecord;
  }
  const { data: assignmentData, error: assignmentError } = await admin
    .from("dog_raisers")
    .select("user_id")
    .eq("dog_id", block.dog_id);
  if (assignmentError) {
    return jsonResponse(500, { error: "Could not load the dog's assigned Raisers." });
  }
  const raiserIds = [...new Set(assignmentData.map((assignment) => assignment.user_id))];
  if (!raiserIds.length && event !== "sitter_feedback_submitted") {
    return jsonResponse(409, { error: "This dog has no assigned Raisers to notify." });
  }
  const { data: actorData, error: actorError } = await admin
    .from("profiles")
    .select("display_name,phone,role")
    .eq("user_id", actorId)
    .maybeSingle();
  if (actorError || !actorData) {
    return jsonResponse(500, { error: "Could not load the account that performed this action." });
  }
  if (
    event === "request_created" &&
    (sittingRequest.status !== "pending" || sittingRequest.sitter_user_id !== actorId)
  ) {
    return jsonResponse(403, { error: "Only the sitter can notify a Raiser about a new request." });
  }
  if (
    event === "request_decided" &&
    (!["accepted", "declined"].includes(sittingRequest.status) ||
      sittingRequest.decided_by !== actorId)
  ) {
    return jsonResponse(403, { error: "Only the account that decided can send this notification." });
  }
  if (event === "request_created" && !actorData.phone) {
    return jsonResponse(409, { error: "Add your phone number in the Portal before requesting a sitting." });
  }
  if (
    event === "request_canceled" &&
    (sittingRequest.status !== "canceled" ||
      sittingRequest.canceled_by !== actorId)
  ) {
    return jsonResponse(403, { error: "Only a party to the canceled request can send this notification." });
  }
  if (
    event === "request_completed" &&
    (sittingRequest.status !== "accepted" ||
      !sittingRequest.completed_by ||
      sittingRequest.completed_by !== actorId)
  ) {
    return jsonResponse(403, { error: "Only the account that confirmed completion can send this notification." });
  }

  if (event === "sitter_feedback_submitted" && feedback === null) {
    return jsonResponse(404, { error: "Sitter feedback was not found." });
  }

  let raiserContact: { display_name: string; phone: string } | null = null;
  if (event === "request_decided" && sittingRequest.status === "accepted") {
    const contactUserId = actorData.role === "master" ? block.raiser_user_id : actorId;
    const { data: contactData, error: contactError } = await admin
      .from("profiles")
      .select("display_name,phone")
      .eq("user_id", contactUserId)
      .maybeSingle();
    if (contactError || !contactData) {
      return jsonResponse(500, { error: "Could not load the Raiser contact information." });
    }
    if (!contactData.phone) {
      return jsonResponse(409, { error: "The Raiser contact must add a phone number before acceptance." });
    }
    raiserContact = contactData;
  }

  let recipientIds: string[];
  if (event === "request_created") {
    recipientIds = raiserIds;
  } else if (event === "sitter_feedback_submitted") {
    const { data: masterProfiles, error: masterError } = await admin
      .from("profiles")
      .select("user_id,email,display_name")
      .eq("role", "master");
    if (masterError) return jsonResponse(500, { error: "Could not load the Master recipients." });
    const primaryMaster = masterProfiles.find(
      (profile) => profile.email.toLowerCase() === "sponsor.collarscholarsuark@gmail.com",
    );
    if (!primaryMaster) {
      return jsonResponse(409, { error: "The primary Master account is not configured for feedback email." });
    }
    recipientIds = [primaryMaster.user_id];
  } else {
    recipientIds = [...new Set([...raiserIds, sittingRequest.sitter_user_id])];
  }
  const actorName = actorData.display_name || "A Collar Scholars member";
  const recipientResults = await Promise.all(recipientIds.map(async (recipientId) => {
    return await admin
      .from("profiles")
      .select("email,display_name,phone")
      .eq("user_id", recipientId)
      .maybeSingle();
  }));
  if (recipientResults.some(({ error, data }) => error || !data)) {
    return jsonResponse(500, { error: "Could not load one or more notification recipients." });
  }
  const recipients = recipientResults.map(({ data }, index) => ({
    id: recipientIds[index],
    profile: data as ProfileRecord,
  }));

  const timeRange = formatTimeRange(sittingRequest.request_start_at, sittingRequest.request_end_at);
  const title = event === "sitter_feedback_submitted"
    ? `Sitter feedback for ${block.dog_name}`
    : event === "request_created"
    ? `New sitting request for ${block.dog_name}`
    : event === "request_decided"
      ? `Sitting request ${sittingRequest.status} for ${block.dog_name}`
      : event === "request_canceled"
        ? `Sitting request canceled for ${block.dog_name}`
        : `Sitting completed for ${block.dog_name}`;
  const details = event === "sitter_feedback_submitted" && feedback
    ? [
      `Sitter: ${feedback.sitter_name}`,
      `Dog: ${block.dog_name}`,
      `Date: ${feedback.sitting_date}`,
      `Volunteer hours: ${feedback.volunteer_hours}`,
      "",
      `Adjustment in the first few hours and over time:\n${feedback.adjustment_notes}`,
      `Children and other pets:\n${feedback.children_pets_notes}`,
      `Grooming:\n${feedback.grooming_notes}`,
      `Greetings with people and other dogs:\n${feedback.greeting_notes}`,
      `Confidence in public:\n${feedback.public_confidence_notes}`,
      `Waited at doorways: ${feedback.doorway_behavior.join(", ")}`,
      `Beds and furniture:\n${feedback.furniture_notes}`,
      `Bathroom trips and accidents:\n${feedback.bathroom_notes}`,
      `Biggest issue:\n${feedback.biggest_issue}`,
      `Overall behavior at home and in public:\n${feedback.overall_behavior}`,
      `Additional comments:\n${feedback.additional_comments}`,
    ].join("\n\n")
    : event === "request_created"
    ? `${actorName} (${actorData.phone}) requested ${timeRange}.`
    : event === "request_decided"
      ? `${actorName} ${sittingRequest.status} the request for ${timeRange}.`
      : event === "request_canceled"
        ? sittingRequest.completed_at
          ? `${actorName} removed the confirmed sitting for ${timeRange}. The sitting record and feedback remain in the club history.`
          : `${actorName} canceled the sitting request for ${timeRange}.`
        : `${actorName} recorded the actual sitting time as ${
          sittingRequest.actual_start_at && sittingRequest.actual_end_at
            ? formatTimeRange(sittingRequest.actual_start_at, sittingRequest.actual_end_at)
            : "unavailable"
        } (approved time: ${timeRange}).`;
  const failures: string[] = [];

  for (const recipient of recipients) {
    const { error: claimError } = await admin
      .from("notification_deliveries")
      .insert({ request_id: requestId, event, recipient_user_id: recipient.id });
    if (claimError?.code === "23505") continue;
    if (claimError) {
      failures.push(`Could not record delivery for ${recipient.profile.email}.`);
      continue;
    }

    try {
      const recipientDetails =
        event === "request_decided" &&
        sittingRequest.status === "accepted" &&
        recipient.id === sittingRequest.sitter_user_id &&
        raiserContact
          ? `${details}\n\nRaiser contact: ${raiserContact.display_name || "Raiser"} (${raiserContact.phone})`
          : details;
      await sendEmail(resendApiKey, emailFrom, recipient.profile, title, title, recipientDetails);
    } catch (error) {
      const { error: cleanupError } = await admin
        .from("notification_deliveries")
        .delete()
        .eq("request_id", requestId)
        .eq("event", event)
        .eq("recipient_user_id", recipient.id);
      failures.push(error instanceof Error ? error.message : "The email provider could not send a notification.");
      if (cleanupError) {
        failures.push(`Could not reset notification delivery for ${recipient.profile.email}.`);
      }
    }
  }

  if (failures.length) {
    return jsonResponse(502, {
      error: "The request was saved, but one or more notification emails could not be sent.",
      details: failures,
    });
  }
  return jsonResponse(200, { sent: true });
});
