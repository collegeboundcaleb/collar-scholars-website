# Collar Scholars

Vue 3, TypeScript, Vuetify, and Supabase web app for Collar Scholars at the University of Arkansas.

## Local development

```sh
npm install
npm run dev
```

Copy `.env.example` to `.env.local` and fill in the Supabase Project URL and publishable/anon key. `.env.local` is ignored by Git. Never put a Supabase service-role key or an email-provider key in a `VITE_` variable.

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

Run [`supabase/migrations/20261109060000_member_phone_and_card_validation.sql`](./supabase/migrations/20261109060000_member_phone_and_card_validation.sql) after migrations 100–500. It stores member phone numbers, requires phone details before sitting requests/acceptances, and enforces the 600-character raiser-card bio limit. Existing members should add their phone number from the Portal; new email/password signups are asked for it.

Run [`supabase/migrations/20261109070000_master_phone_management.sql`](./supabase/migrations/20261109070000_master_phone_management.sql) after migration 600 to allow Masters to correct member phone numbers from Officer Tools → Members & roles. Members can still update their own number in the Portal.

Run [`supabase/migrations/20261109080000_us_phone_format.sql`](./supabase/migrations/20261109080000_us_phone_format.sql) after migration 700. Phone inputs accept 10 U.S. digits only and display/store them as `(405) 404-8425`; country codes are rejected. Existing numbers that do not contain exactly 10 digits are cleared and need to be re-entered by the member or a Master.

Run [`supabase/migrations/20261109090000_remove_confirmed_sittings.sql`](./supabase/migrations/20261109090000_remove_confirmed_sittings.sql) after migration 800. Assigned Raisers and Masters can remove accepted sittings, including already completed ones. The request is marked canceled/removed, but its completion history and feedback remain available for bookkeeping.

The portal is available at `/portal` to all signed-in roles. Sitter/raiser resources are limited to Masters, Raisers, and Sitters; raiser operations resources are limited to Masters and Raisers. Masters can manage portal text, links, visibility, and ordering from **Member Portal → Manage Portal Content**. Public-page editing and site-wide appearance controls are not included yet.

After the fourth migration, use **Member Portal → Manage dogs & Raisers** as a Master to create each dog and assign one or more accounts with the Raiser role. Existing dogs are seeded from current raiser cards and availability; review their assignments, since the migration can only infer assignments from linked Raiser accounts and availability creators.

Masters and assigned Raisers can use **Member Portal → Dogs & sitter feedback** to review each dog’s submitted forms and update its current public card. Masters can create a missing card and manage its photo. Sitters can submit feedback from an accepted request after the scheduled or Raiser-recorded actual end time, even before a Raiser confirms completion.

Raiser-card creation requires selecting an account with the Raiser role and a dog already listed under **Dogs & Raisers**. Bio text is limited to 600 characters. Sort order controls the card’s position within its section: lower numbers appear first; increments of 10 leave room to insert cards between them.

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

### 5. Configure sitting-request emails

The `send-sitting-notification` Supabase Edge Function emails all assigned Raisers about new requests, and the assigned Raisers and sitter about decisions, cancellations/removals, and completed sittings through Resend. Removing an accepted sitting emails the sitter (and assigned Raisers); removal of a completed sitting is identified as such, and the record and feedback remain in history. A new-request email includes the sitter’s phone number; when accepted, the sitter’s email includes the Raiser contact’s phone number. Submitted feedback is emailed to `sponsor.collarscholarsuark@gmail.com`.

1. Create a Resend account and verify a sender domain. Production delivery requires a domain whose DNS records you can configure; without one, use Resend’s restricted test sending only.
2. Install/use the Supabase CLI, log in, and link the project from this client directory:

   ```sh
   npx supabase login
   npx supabase link --project-ref your-project-ref
   ```

3. In **Project Settings → Edge Functions → Secrets**, set:
   - `RESEND_API_KEY`: your Resend API key.
   - `EMAIL_FROM`: a sender using your verified domain, such as `Collar Scholars <sitting@your-verified-domain>`.

   Supabase supplies the project URL and server keys to deployed functions. The function requires the service-role key only server-side. Never put Resend or service-role keys in `.env.local` or a `VITE_` variable.

4. Deploy the function after every function change:

   ```sh
   npx supabase functions deploy send-sitting-notification
   ```

5. Test by creating a sitting request, then submit feedback after its accepted sitting ends. Request updates should email the assigned Raisers and sitter; the completed feedback survey should email `sponsor.collarscholarsuark@gmail.com`. Check the Edge Function logs and Resend’s email logs if delivery fails. Resend’s test sender is restricted to verified recipients, so verify your sender domain before real club use.

Email failures are reported in the sitter sheet; the sitting request or feedback remains saved. A sitter can retry a failed feedback email from the request. Configure and test the sender before relying on notifications.

### Roles and access

- **Master:** officer tools, role assignment, raiser-card management, all sitting-request history, completion oversight, and all dog feedback forms. The primary sponsor Master cannot be demoted.
- **Raiser:** shares dog management with other assigned Raisers, posts availability for assigned dogs, reviews requests, and records the actual start/end after a sitting is complete. Raisers cannot request time for a dog they are assigned to.
- **Sitter:** views open availability, requests time, can cancel their own pending or accepted request, and submits a feedback survey after an accepted sitting ends.
- **General Member:** public site only; no sitting sheet.

Masters manage dog records and assignments, with support for multiple Raisers per dog. Availability uses Central Time, 15-minute increments, and a 30-minute minimum. Requests reserve only their requested interval. Pending/accepted overlaps are rejected by the database; after acceptance, unclaimed portions remain open. Completed sittings keep their approved interval and separately record actual times for bookkeeping. Weekly recurrence is intentionally not part of this first version.
