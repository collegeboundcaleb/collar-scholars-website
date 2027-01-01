# Collar Scholars

Vue 3, TypeScript, Vuetify, and Supabase web app for Collar Scholars at the University of Arkansas.

## Local development

```sh
npm install
npm run dev
```

Copy `.env.example` to `.env.local` and fill in the Supabase Project URL and publishable/anon key. `.env.local` is ignored by Git. Never put a Supabase service-role key in a `VITE_` variable.

Run the type check and production build with:

```sh
npm run build
```

## Supabase setup

### 1. Create a project and configure Auth

Create a Supabase project in a US region. In **Authentication → URL Configuration**:

- Set the Site URL to `http://localhost:5173` for local development.
- Add `http://localhost:5173/**` to the allowed redirect URLs.
- Add the deployed site URL and its `/login` callback URL before production.

Enable email/password sign-in and email confirmation. Keep confirmation enabled so accounts verify control of their email. The application assigns the `member` role to every new account; users cannot assign or change their own roles.

To enable Google sign-in:

1. In Google Cloud Console, create a **Web application** OAuth client and add this Supabase callback URL under **Authorized redirect URIs**: `https://your-project-ref.supabase.co/auth/v1/callback`.
2. In Supabase, open **Authentication → Providers → Google**, enable the provider, and enter the Google client ID and client secret.
3. Keep `http://localhost:5173/**` in Supabase's allowed redirect URLs for local testing.

The client ID and secret belong in Supabase's provider settings, not in `.env.local` or frontend code.

### 2. Apply the database migration

Open **SQL Editor → New query** in the Supabase dashboard and run these files in order, copying each complete file into a separate query and clicking **Run**:

[`supabase/migrations/20261109010000_initial_app.sql`](./supabase/migrations/20261109010000_initial_app.sql)

It creates profiles and role enforcement, seeds the existing 13 public raiser cards, creates availability and sitting-request tables, installs the transactional request/decision/cancellation functions, applies Row Level Security policies, and creates the public-read/Master-write `raiser-photos` bucket.

The existing profile photos continue to display from the bundled assets until a Master replaces them with an uploaded Storage photo.

If the initial migration was already applied, do not run it again. Run [`supabase/migrations/20261109020000_sync_google_profile_names.sql`](./supabase/migrations/20261109020000_sync_google_profile_names.sql) if it has not already been applied. It maps Google first/last names into profile display names and repairs profiles for existing Auth users.

Run [`supabase/migrations/20261109030000_member_portal_resources.sql`](./supabase/migrations/20261109030000_member_portal_resources.sql) once to create role-restricted portal sections and editable links, add Row Level Security, and seed the member resource library. This migration intentionally does not add the retired Google Sitter Calendar link; members use the in-app Sitter Sheet.

Run [`supabase/migrations/20261109040000_sitting_workflow_and_shared_dogs.sql`](./supabase/migrations/20261109040000_sitting_workflow_and_shared_dogs.sql) once to create dog records and shared Raiser assignments, migrate existing availability to dogs, and enable actual sitting-time completion records. This migration assumes the first three migrations have already been applied. If existing active blocks overlap for the same dog, the migration stops without adding the shared-dog constraint; resolve those overlaps in the Sitter Sheet and run it again.

Run [`supabase/migrations/20261109050000_sitter_feedback_and_primary_master.sql`](./supabase/migrations/20261109050000_sitter_feedback_and_primary_master.sql) after the first four migrations. It adds the sitter survey, dog feedback access, Master sitting history, and protects `sponsor.collarscholarsuark@gmail.com` from role demotion, including by another Master.

Run [`supabase/migrations/20261109060000_member_phone_and_card_validation.sql`](./supabase/migrations/20261109060000_member_phone_and_card_validation.sql) after migrations 100–500. It enforces the 600-character raiser-card bio limit.

Run [`supabase/migrations/20261109090000_remove_confirmed_sittings.sql`](./supabase/migrations/20261109090000_remove_confirmed_sittings.sql) after migration 600. Assigned Raisers and Masters can remove accepted sittings, including already completed ones. The request is marked canceled/removed, but its completion history and feedback remain available for bookkeeping.

Run [`supabase/migrations/20261214010000_dog_sitter_sheets.sql`](./supabase/migrations/20261214010000_dog_sitter_sheets.sql) after migration 900. It creates a private Storage bucket for one replaceable PDF sitter sheet per dog, with a 5 MB limit and access restricted to that dog's assigned Raisers and Masters. Assigned Raisers can upload, download, and replace sheets from the Sitter Sheet; Masters can manage sheets under **Member Portal → Manage dogs & Raisers**. Replacements use the same storage path, so a successful upload replaces the previous file instead of keeping old copies.

Before applying [`supabase/migrations/20261214020000_remove_notifications_and_member_phone.sql`](./supabase/migrations/20261214020000_remove_notifications_and_member_phone.sql), delete any previously deployed `send-sitting-notification` Edge Function from **Supabase Dashboard → Edge Functions** and remove secrets configured solely for it. Removing its source from this repository does not delete a deployed function. Then run the migration after the sitter-sheet migration; it removes the retired delivery table and member phone fields and restores sitting requests that do not depend on phone details. Existing projects should apply it once.

Run [`supabase/migrations/20261214030000_accepted_sitting_contacts.sql`](./supabase/migrations/20261214030000_accepted_sitting_contacts.sql) after migration 200. It adds an optional phone number to each member profile and shares contact details only with the sitter and assigned Raisers after a sitting is accepted. Accepted sitters can view the dog’s PDF sheet in the Sitter Sheet or download it.

Run [`supabase/migrations/20261214040000_format_us_phone_numbers.sql`](./supabase/migrations/20261214040000_format_us_phone_numbers.sql) after migration 300. It formats existing 10-digit numbers as `(405) 404-8425`, converts 11-digit numbers beginning with `1`, and stores future numbers in that format. Other existing numbers are left untouched; members can clear and re-enter those as 10-digit U.S. numbers.

Run [`supabase/migrations/20261214050000_feedback_available_after_acceptance.sql`](./supabase/migrations/20261214050000_feedback_available_after_acceptance.sql) after migration 400. It temporarily makes the sitter feedback form available as soon as a request is accepted; migration 800 restores the sitting-end requirement.

Run [`supabase/migrations/20261214060000_doorway_feedback_answers.sql`](./supabase/migrations/20261214060000_doorway_feedback_answers.sql) after migration 500. It validates one answer each for waiting at a doorway and bolting through, while leaving previously submitted feedback unchanged.

Run [`supabase/migrations/20261214070000_sitter_feedback_admin_adjustments.sql`](./supabase/migrations/20261214070000_sitter_feedback_admin_adjustments.sql) after migration 600. It raises the sitting-hours limit to 504, derives submitted hours and start date from the requested Sitter Sheet time, makes those values read-only to Sitters, and lets Masters correct them from the dog feedback page.

Run [`supabase/migrations/20261214080000_sitter_feedback_end_time_and_raiser_edits.sql`](./supabase/migrations/20261214080000_sitter_feedback_end_time_and_raiser_edits.sql) after migration 700. This was the previous feedback workflow; the newer draft-and-approval migration below supersedes its submission and editing rules.

Run [`supabase/migrations/20261214090000_public_page_content.sql`](./supabase/migrations/20261214090000_public_page_content.sql) after migration 800. It creates editable content for the Get Involved, Events, Raisers, and Support pages, plus a public media bucket for Master-uploaded JPG, PNG, WebP, and PDF flyers (8 MB maximum). Anyone can read published content and media; only Masters can edit pages or upload media.

Run [`supabase/migrations/20261214100000_home_page_content.sql`](./supabase/migrations/20261214100000_home_page_content.sql) after migration 900. It enables Master editing for the landing-page hero and About Us section, including their text, buttons, and images.

Run [`supabase/migrations/20261215143000_expand_raiser_bio_limit.sql`](./supabase/migrations/20261215143000_expand_raiser_bio_limit.sql) after migration 1000. It raises the Raiser-card biography limit to 1,000 characters.

Run [`supabase/migrations/20261215144300_raiser_card_update_column_guard.sql`](./supabase/migrations/20261215144300_raiser_card_update_column_guard.sql) after migration 1430. It limits assigned Raisers to editing card names, dates, biographies, and social links. Migration 161400 later permits assigned Raisers to replace the card photo; Masters retain full card management, including publication, ordering, and Raiser assignments.

Run [`supabase/migrations/20261216100000_recurring_availability.sql`](./supabase/migrations/20261216100000_recurring_availability.sql) after migration 151443. It adds transactional weekly availability creation for assigned Raisers and Masters, creating each occurrence as a normal available sitting slot. A recurring schedule supports up to 104 weekly occurrences and rolls back entirely if any occurrence is invalid or overlaps existing availability.

Run [`supabase/migrations/20261216110000_allow_unassigned_active_dogs.sql`](./supabase/migrations/20261216110000_allow_unassigned_active_dogs.sql) after migration 161000. It allows active dogs and their current Raiser cards to have no assigned Raiser; the assignment remains optional, with all other dog permissions and sitting-request safeguards preserved.

Run [`supabase/migrations/20261216120000_multi_raiser_alumni_cards.sql`](./supabase/migrations/20261216120000_multi_raiser_alumni_cards.sql) after migration 161100. It adds multiple optional Raiser account links to Alumni cards and backfills each existing single-account Alumni link.

Run [`supabase/migrations/20261216130000_raisers_can_edit_alumni_cards.sql`](./supabase/migrations/20261216130000_raisers_can_edit_alumni_cards.sql) after migration 161200. It grants assigned Raisers access to read and update the Alumni card for their dog, while retaining the existing column restrictions on Raiser edits. It also backfills Alumni card links from existing dog assignments. Masters continue to manage Raiser assignments; changes to Alumni-card assignments are synchronized with the dog's assignments.

Run [`supabase/migrations/20261216140000_raiser_card_photo_uploads.sql`](./supabase/migrations/20261216140000_raiser_card_photo_uploads.sql) after migration 161300. It lets assigned Raisers replace their card photo in place, so the prior image is overwritten rather than left behind, and limits new uploads/deletions to their own folder. Raisers still cannot change card assignments, publication, or ordering.

Run [`supabase/migrations/20261217100000_member_account_archiving.sql`](./supabase/migrations/20261217100000_member_account_archiving.sql) after migration 161400. It copies Supabase Auth’s successful sign-in timestamp into each profile, archives non-Master accounts after 30 days without portal activity using a daily `pg_cron` job, and adds Master-only archive/reinstate actions. Portal activity updates the last-visited timestamp no more than once every 15 minutes while a signed-in user is active. Never-signed-in accounts use their profile creation time as the inactivity baseline. Returning to the portal automatically reinstates an account; officer reinstatement provides a fresh 30-day grace period. Archiving only changes the Master account list and leaves roles, dog assignments, and app permissions intact.

Migration [`supabase/migrations/20261217110000_grant_member_archive_column_access.sql`](./supabase/migrations/20261217110000_grant_member_archive_column_access.sql) restores authenticated read access to the four archive fields added above. Apply it if migration 17100000 was already run before this permission fix.

Migration [`supabase/migrations/20261217120000_track_member_portal_activity.sql`](./supabase/migrations/20261217120000_track_member_portal_activity.sql) adds the throttled activity-recording function. Apply it if migration 17100000 was already run before portal activity tracking was added.

Migration [`supabase/migrations/20261217130000_auto_provision_member_profiles.sql`](./supabase/migrations/20261217130000_auto_provision_member_profiles.sql) reasserts automatic profile creation for new Auth users and backfills existing users who are missing a profile. New profiles use the default General Member role.

Migration [`supabase/migrations/20261217140000_allow_members_to_update_display_name.sql`](./supabase/migrations/20261217140000_allow_members_to_update_display_name.sql) adds a self-only RPC for members to update their portal display name without changing their Google profile or role.

Migration [`supabase/migrations/20261217150000_split_member_name_inputs.sql`](./supabase/migrations/20261217150000_split_member_name_inputs.sql) changes the name editor to require a first name with an optional last name, storing the trimmed parts together as the app display name.

Migration [`supabase/migrations/20261217160000_master_manage_member_names.sql`](./supabase/migrations/20261217160000_master_manage_member_names.sql) adds a Master-only RPC so officers can update a member’s app display name from **Account access**.

Migration [`supabase/migrations/20261217170000_sitter_feedback_drafts_and_approval.sql`](./supabase/migrations/20261217170000_sitter_feedback_drafts_and_approval.sql) replaces the old feedback lifecycle with saved drafts, sitter submission, Raiser/Master approval, actual start/end-derived service hours, Raiser time-adjustment history, and Master-only time edits after approval. It also exposes accepted sitter contact details to Masters for follow-up. Apply it after the earlier migrations before deploying the updated client.

Migration [`supabase/migrations/20261218020000_feedback_cleanup_controls.sql`](./supabase/migrations/20261218020000_feedback_cleanup_controls.sql) lets Sitters discard their own unsubmitted drafts and lets assigned Raisers or Masters close an overdue accepted sitting as not held when no feedback has been saved. The sitting remains in history, and submitted or approved feedback cannot be discarded. Apply it after the feedback lifecycle migration and before deploying this client update.

Migration [`supabase/migrations/20270101123000_validate_raiser_card_urls.sql`](./supabase/migrations/20270101123000_validate_raiser_card_urls.sql) removes legacy Raiser-card links that are empty or use an unsafe URL format, then enforces HTTP/HTTPS-only Instagram and Facebook URLs in the database. Apply it before deploying the URL-validation client update.

Migration [`supabase/migrations/20270101130000_remove_private_seed_links.sql`](./supabase/migrations/20270101130000_remove_private_seed_links.sql) removes access-bearing GroupMe, Google Drive, Google form, spreadsheet, and document-edit links from existing portal data. Organization-specific links should be configured through **Member Portal → Manage Portal Content** rather than committed to source control.

The portal is available at `/portal` to all signed-in roles. Sitter/raiser resources are limited to Masters, Raisers, and Sitters; raiser operations resources are limited to Masters and Raisers. Masters can manage portal text, links, visibility, and ordering from **Member Portal → Manage Portal Content**, and public page content from **Member Portal → Manage Public Pages**. Public-page fields include section text, buttons and links, the Google Calendar embed URL, Support-page flyer uploads, and the landing page’s hero and About Us content.

After the fourth migration, use **Member Portal → Manage dogs & Raisers** as a Master to create each dog and assign one or more accounts with the Raiser role. Existing dogs are seeded from current raiser cards and availability; review their assignments, since the migration can only infer assignments from linked Raiser accounts and availability creators.

Masters and assigned Raisers can use **Member Portal → Dogs & sitter feedback** to review and approve submitted forms. Sitters can save drafts from the start of an accepted sitting, submit after the actual end time, or log an unscheduled sitting from History. Raisers can adjust only actual times when approving and must provide a reason; the sitter sees the before/after times and reason in History. Masters can edit actual times after approval.

Raiser-card creation requires selecting an account with the Raiser role and a dog already listed under **Dogs & Raisers**. Bio text is limited to 1,000 characters. Sort order controls the card’s position within its section: lower numbers appear first; increments of 10 leave room to insert cards between them.

Uploads are size-limited in both the client and Supabase Storage: Raiser photos are capped at 10 MB, sitter sheets at 5 MB, and public-page images/flyers at 8 MB.

### 3. Configure the first Master

1. Create/sign in to the first account using the intended Master email. Verify it if you used email/password; Google accounts are verified by Google.
2. In SQL Editor, replace the example email below with that account’s email and run:

   ```sql
   update public.profiles
   set role = 'master', updated_at = now()
   where lower(email) = lower('replace-with-first-master-email@example.com');
   ```

3. Check that exactly one profile row was updated. The Officer Tools page can then grant roles to other verified accounts. Use individual officer accounts rather than sharing a Master login. If zero rows were updated, confirm you used the exact email for the Supabase Auth account and that a row exists in `public.profiles`.

The database prevents demoting the primary sponsor Master and the last remaining Master. If the update affects zero rows, verify the address and complete email confirmation before retrying.

### 4. Set client environment variables

Copy `.env.example` to `.env.local` and set:

```dotenv
VITE_SUPABASE_URL=https://your-project-id.supabase.co
VITE_SUPABASE_ANON_KEY=your-publishable-or-anon-key
```

These are browser-side project identifiers/keys protected by the database policies. The service-role key must never be exposed to the client or committed.

### Roles and access

- **Master:** officer tools, role assignment, raiser-card management, all sitting-request history, completion oversight, and all dog feedback forms. The primary sponsor Master cannot be demoted.
- **Raiser:** shares dog management with other assigned Raisers, posts availability for assigned dogs, reviews requests, and records the actual start/end after a sitting is complete. Raisers cannot request time for a dog they are assigned to.
- **Sitter:** views open availability, requests time, can cancel their own pending or accepted request, and submits a feedback survey after an accepted sitting ends.
- **General Member:** public site only; no sitting sheet.

Masters manage dog records and assignments, with support for multiple Raisers per dog. Availability uses Central Time, 15-minute increments, and a 30-minute minimum. Requests reserve only their requested interval. Pending/accepted overlaps are rejected by the database; after acceptance, unclaimed portions remain open. Completed sittings keep their approved interval and separately record actual times for bookkeeping. Recurring weekly availability is limited to 104 occurrences and is applied transactionally, so the entire schedule is rejected if an occurrence is invalid or overlaps existing availability.
