# Collar Scholars

A full-stack member portal and public website for the University of Arkansas Collar Scholars program.

## Highlights

- Public organization pages with officer-managed content and media
- Role-based member portal for Masters, Raisers, Sitters, and General Members
- Dog assignments, recurring availability, sitting requests, and feedback workflows
- Supabase authentication, PostgreSQL database policies, and managed file storage
- Responsive Vue 3 interface built with TypeScript and Vuetify

## Tech stack

- Vue 3 and Vue Router
- TypeScript and Vite
- Vuetify
- Supabase Auth, Database, and Storage

## Run locally

The application lives in [`Client/collar-schollars-client`](./Client/collar-schollars-client).

```sh
cd Client/collar-schollars-client
npm install
cp .env.example .env.local
npm run dev
```

Set `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` in `.env.local`. Never commit local environment files or place a Supabase service-role key in frontend configuration.

See the [application README](./Client/collar-schollars-client/README.md) for database migrations and deployment details.
