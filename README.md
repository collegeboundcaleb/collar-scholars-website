# Collar Scholars

### A full-stack website and operations portal for a student-led service-dog organization

Collar Scholars at the University of Arkansas supports Canine Companions puppy raisers, sitters, officers, and community members. This project replaces scattered calendars, documents, forms, and manual coordination with one responsive application for the organization's public presence and day-to-day operations.

Built with **Vue 3, TypeScript, Vuetify, Supabase, and PostgreSQL**, the platform combines a public marketing site with a role-based member portal, scheduling engine, approval workflow, content management system, and secure file storage.

<p align="center">
  <img src="./Client/collar-schollars-client/src/assets/images/donateImageStash.png" alt="Collar Scholars service-dog fundraiser artwork featuring Stash" width="900">
</p>

## Why I Built It

The organization needed more than a brochure website. Its members were coordinating:

- Puppy-sitting availability and time requests
- Multiple raisers assigned to the same dog
- Post-sitting feedback and service-hour records
- Member access, roles, and officer responsibilities
- Public page updates, photos, flyers, and resource links

This application consolidates those workflows while keeping sensitive member information and operational records protected behind database-enforced access rules.

## Product Highlights

### Public Website

- Responsive landing, Events, Get Involved, Raisers, and Support pages
- Officer-managed text, calls to action, links, images, and uploaded media
- Current raiser and alumni profiles with search, sorting, and editable social links
- Embedded event calendar and public support/fundraising content
- Graceful fallback content when dynamic content is unavailable

### Member Portal

Four application roles provide access tailored to each member's responsibilities:

| Role | Key capabilities |
| --- | --- |
| **Master** | Manage accounts and roles, public content, portal resources, dogs, raisers, sittings, and feedback |
| **Raiser** | Manage assigned dogs, availability, requests, sitter sheets, feedback approvals, and public cards |
| **Sitter** | Find open intervals, reserve sitting time, manage requests, access accepted-sitting contacts, and submit feedback |
| **General Member** | Access the public site and general member resources |

### Scheduling and Sitting Workflow

- Central Time handling with 15-minute increments and a 30-minute minimum duration
- One-time and recurring weekly availability
- Partial-interval requests that keep unclaimed portions available
- Database-level prevention of overlapping pending or accepted reservations
- Request acceptance, decline, cancellation, and removal flows
- Sitter history, Raiser review, and Master oversight
- Required sitter-sheet PDFs with role- and dog-specific access

### Feedback and Accountability

- Saved feedback drafts and a submit-to-approve lifecycle
- Sitter, Raiser, and Master views based on assigned relationships
- Actual start/end time capture and calculated volunteer hours
- Auditable Raiser time adjustments with required reasons
- Master-only post-approval corrections
- Cleanup controls for overdue sittings without deleting submitted records

### Content and Account Operations

- In-app CMS for public pages and member resources
- Image and flyer uploads with type and size limits
- Automatic profile provisioning from Supabase Auth
- Email/password and Google authentication support
- Member self-service profile updates
- Inactivity tracking, archival, and reinstatement
- Protection against demoting the last or primary Master account

## Engineering Highlights

This project emphasizes correctness and access control at the data layer rather than relying only on client-side route guards.

- **PostgreSQL Row Level Security** protects records according to user role and dog assignment.
- **Transactional RPC functions** coordinate state transitions for availability, requests, approvals, and role-sensitive updates.
- **Exclusion constraints using `btree_gist`** reject overlapping time ranges at the database level, avoiding race-condition double bookings.
- **Router metadata and guards** provide role-aware navigation and a clear access-denied experience.
- **Supabase Storage policies** restrict uploads and downloads for Raiser photos, public media, and private sitter sheets.
- **Composed migrations** document the schema's evolution across 35 versioned SQL migrations.
- **Typed service boundaries** keep Supabase access outside most presentation code.
- **Centralized time helpers** handle the application's Central Time conventions and DST-aware conversion.
- **Compensating cleanup** handles failed uploads and photo replacement without silently leaving inconsistent application state.

## Architecture

```mermaid
flowchart LR
    Browser["Vue 3 SPA\nTypeScript + Vuetify"]
    Router["Vue Router\nRole guards"]
    Services["Typed service layer"]
    Auth["Supabase Auth"]
    Data["PostgreSQL\nRLS + RPC + constraints"]
    Storage["Supabase Storage\nPublic and private buckets"]

    Browser --> Router
    Router --> Services
    Services --> Auth
    Services --> Data
    Services --> Storage
    Auth --> Data
```

The browser receives only Supabase project identifiers and the publishable/anonymous key. Authorization is enforced again in PostgreSQL, so changing client code or bypassing route guards does not grant additional access. No service-role key belongs in this repository or any `VITE_` variable.

Private operational resources are intentionally absent from migrations and application defaults. Officers add organization-specific invitation and document links through the role-restricted portal CMS in the deployed database.

## Tech Stack

### Frontend

- Vue 3 with the Composition API
- TypeScript
- Vue Router
- Vuetify 4
- Vite
- Material Design Icons

### Backend and Data

- Supabase Auth
- PostgreSQL
- Row Level Security
- PL/pgSQL functions and transactional RPCs
- Supabase Storage
- `pg_cron` for account lifecycle automation

### Tooling

- ESLint and Oxlint
- Prettier
- `vue-tsc`
- Vercel SPA rewrites

## Repository Guide

The application is located in [`Client/collar-schollars-client`](./Client/collar-schollars-client).

```text
Client/collar-schollars-client/
|-- src/
|   |-- components/      # Shared and feature-specific Vue components
|   |-- composables/     # Reusable reactive behavior
|   |-- lib/             # Authentication and domain utilities
|   |-- router/          # Routes and role-aware navigation guards
|   |-- services/        # Typed Supabase and storage integrations
|   |-- types/           # Shared application models
|   `-- views/           # Public and private application screens
|-- supabase/
|   `-- migrations/      # Versioned schema, policy, RPC, and storage changes
|-- vite.config.ts
|-- vercel.json
`-- README.md            # Detailed Supabase setup and migration runbook
```

Good starting points for reviewing the code:

- [`src/router/index.ts`](./Client/collar-schollars-client/src/router/index.ts) - route structure and role checks
- [`src/services/scheduling.ts`](./Client/collar-schollars-client/src/services/scheduling.ts) - scheduling workflow boundary
- [`src/views/private/SitterSignUp.vue`](./Client/collar-schollars-client/src/views/private/SitterSignUp.vue) - the primary operational interface
- [`src/views/private/OfficerView.vue`](./Client/collar-schollars-client/src/views/private/OfficerView.vue) - account and content administration
- [`supabase/migrations`](./Client/collar-schollars-client/supabase/migrations) - database schema, functions, constraints, and policies

## Run Locally

### Prerequisites

- Node.js `22.18+` or `24.12+`
- npm
- A Supabase project for authenticated and data-backed features

### 1. Install dependencies

```sh
cd Client/collar-schollars-client
npm install
```

### 2. Configure Supabase

```sh
cp .env.example .env.local
```

Set the two browser-safe project values:

```dotenv
VITE_SUPABASE_URL=https://your-project-id.supabase.co
VITE_SUPABASE_ANON_KEY=your-publishable-or-anon-key
```

Do not expose a Supabase service-role key to the frontend.

### 3. Apply the database migrations

Apply the SQL files in [`supabase/migrations`](./Client/collar-schollars-client/supabase/migrations) in filename order. The [application README](./Client/collar-schollars-client/README.md) documents each migration, Supabase Auth configuration, OAuth setup, the first Master account, storage behavior, and operational considerations.

### 4. Start the application

```sh
npm run dev
```

Vite serves the application at `http://localhost:5173` by default.

## Quality Checks

```sh
# Type-check and create a production build
npm run build

# Run configured lint checks
npm run lint

# Format application source
npm run format

# Preview the production bundle
npm run preview
```

## Deployment

The frontend is configured for deployment on Vercel:

1. Use `Client/collar-schollars-client` as the project root.
2. Set `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` in the deployment environment.
3. Configure the deployed origin and login callback in Supabase Auth.
4. Use `npm run build` as the build command.
5. Deploy the generated `dist` directory.

[`vercel.json`](./Client/collar-schollars-client/vercel.json) rewrites application routes to `index.html` for Vue Router's history mode.

## What This Project Demonstrates

- Translating real operational problems into complete user workflows
- Designing role-aware interfaces for multiple non-technical user groups
- Modeling relationships across people, dogs, availability, requests, files, and approvals
- Enforcing authorization and business invariants with PostgreSQL rather than UI assumptions
- Managing an evolving schema through versioned, auditable migrations
- Building secure upload and replacement flows for public and private content
- Balancing maintainability, usability, data integrity, and deployment readiness in a production-oriented application

## Additional Documentation

See the [application README](./Client/collar-schollars-client/README.md) for the full local-development, database, authentication, migration, access-control, and deployment runbook.

## License

The source code is available under the [MIT License](./LICENSE). Photographs, graphics, logos, organization names, and other branding/media assets are excluded from that license and remain subject to their respective owners' rights.

---

Created by **Caleb** for Collar Scholars at the University of Arkansas.

GitHub: [@collegeboundcaleb](https://github.com/collegeboundcaleb)
