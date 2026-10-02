<script setup lang="ts">
type PortalSection = {
  title: string;
  description: string;
  icon: string;
  to: string;
};

type PortalRole = {
  eyebrow: string;
  title: string;
  description: string;
  icon: string;
  accent: string;
  sections: PortalSection[];
};

const roles: PortalRole[] = [
  {
    eyebrow: "For everyone in the pack",
    title: "General members",
    description: "Stay connected to the people, pups, and opportunities that make Collar Scholars special.",
    icon: "mdi-account-group-outline",
    accent: "teal",
    sections: [
      { title: "My profile", description: "Update your member details", icon: "mdi-account-circle-outline", to: "/portal" },
      { title: "Service hours", description: "See your impact at a glance", icon: "mdi-chart-box-outline", to: "/portal" },
      { title: "Upcoming events", description: "Find your next way to help", icon: "mdi-calendar-blank-outline", to: "/portal" },
    ],
  },
  {
    eyebrow: "For dependable helpers",
    title: "Sitters",
    description: "Find a good fit, pick up a shift, and make a difference one sitting at a time.",
    icon: "mdi-dog-side",
    accent: "coral",
    sections: [
      { title: "Sit our puppies", description: "Browse open sitting opportunities", icon: "mdi-heart-outline", to: "/sitter-signup" },
      { title: "My sitting schedule", description: "Review your upcoming shifts", icon: "mdi-calendar-check-outline", to: "/portal" },
      { title: "Sitter resources", description: "Helpful guides for every visit", icon: "mdi-book-open-page-variant-outline", to: "/portal" },
    ],
  },
  {
    eyebrow: "For our puppy families",
    title: "Raisers",
    description: "Keep your puppy’s care organized and make it easy for our community to lend a hand.",
    icon: "mdi-home-heart",
    accent: "gold",
    sections: [
      { title: "Manage Sitting Times", description: "Create and update open shifts", icon: "mdi-clock-edit-outline", to: "/raiser-signup" },
      { title: "Change Raiser Card", description: "Keep your puppy’s profile current", icon: "mdi-card-account-details-outline", to: "/portal" },
      { title: "Puppy progress", description: "Track milestones and updates", icon: "mdi-star-four-points-outline", to: "/portal" },
    ],
  },
];
</script>

<template>
  <main class="portal-page">
    <section class="portal-intro">
      <div class="intro-copy">
        <p class="kicker">Collar Scholars / Member portal</p>
        <h1>Learning, training, and growing.</h1>
        <p class="intro-text">Choose your space and take the next step in raising future service dogs.</p>
      </div>
      <div class="intro-mark" aria-hidden="true">
        <v-icon icon="mdi-paw" size="54" />
      </div>
    </section>

    <section class="role-grid" aria-label="Portal sections">
      <article v-for="role in roles" :key="role.title" class="role-panel" :class="`role-${role.accent}`">
        <div class="role-heading">
          <div class="role-icon"><v-icon :icon="role.icon" size="30" /></div>
          <p class="role-eyebrow">{{ role.eyebrow }}</p>
        </div>
        <h2>{{ role.title }}</h2>
        <p class="role-description">{{ role.description }}</p>

        <div class="section-list">
          <router-link
            v-for="section in role.sections"
            :key="section.title"
            :to="section.to"
            class="section-link"
            :class="{ 'section-link-placeholder': !['Sit our puppies', 'Manage Sitting Times'].includes(section.title) }"
          >
            <span class="section-link-icon"><v-icon :icon="section.icon" size="20" /></span>
            <span class="section-link-copy">
              <strong>{{ section.title }}</strong>
              <small>{{ section.description }}</small>
            </span>
            <v-icon class="section-arrow" icon="mdi-arrow-up-right" size="19" />
          </router-link>
        </div>
      </article>
    </section>
  </main>
</template>

<style scoped>
.portal-page {
  --ink: #122536;
  --muted: #61717a;
  max-width: 1440px;
  margin: 0 auto;
  padding: 42px clamp(20px, 5vw, 76px) 96px;
  background: #f4f8fb;
}

.portal-intro {
  display: flex;
  align-items: flex-end;
  justify-content: space-between;
  gap: 32px;
  padding: 10px 0 30px;
}

.kicker, .role-eyebrow {
  margin: 0 0 16px;
  color: #007fae;
  font-size: 0.72rem;
  font-weight: 800;
  letter-spacing: 0.14em;
  text-transform: uppercase;
}

h1, h2, p { margin-top: 0; }

h1 {
  max-width: 650px;
  margin-bottom: 16px;
  color: var(--ink);
  font-size: clamp(2.25rem, 4vw, 4.1rem);
  font-weight: 800;
  letter-spacing: -0.04em;
  line-height: 0.96;
}

.intro-text {
  max-width: 520px;
  margin-bottom: 0;
  color: var(--muted);
  font-size: 1.08rem;
}

.intro-mark {
  display: grid;
  width: 88px;
  height: 88px;
  flex: 0 0 auto;
  place-items: center;
  border: 1px solid rgba(18, 37, 54, 0.1);
  border-radius: 50%;
  color: #122536;
  background: #fdbb30;
  transform: rotate(10deg);
}

.role-grid {
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  gap: 18px;
}

.role-panel {
  position: relative;
  display: flex;
  min-height: 490px;
  flex-direction: column;
  overflow: hidden;
  padding: 32px 28px 18px;
  border: 1px solid rgba(18, 37, 54, 0.08);
  border-radius: 8px;
  background: #ffffff;
  box-shadow: 0 18px 46px rgba(18, 37, 54, 0.07);
}

.role-panel::before {
  position: absolute;
  top: 0;
  left: 0;
  width: 100%;
  height: 6px;
  background: var(--role-color);
  content: "";
}

.role-teal { --role-color: #007fae; }
.role-coral { --role-color: #d9364f; }
.role-gold { --role-color: #c88600; }

.role-heading {
  display: flex;
  align-items: center;
  gap: 14px;
  margin-bottom: 28px;
}

.role-icon {
  display: grid;
  width: 58px;
  height: 58px;
  place-items: center;
  border-radius: 50%;
  color: var(--role-color);
  background: color-mix(in srgb, var(--role-color) 13%, white);
}

.role-eyebrow { margin: 0; color: var(--role-color); }

h2 {
  margin-bottom: 12px;
  color: var(--ink);
  font-size: 1.65rem;
  font-weight: 800;
  letter-spacing: -0.02em;
}

.role-description {
  min-height: 72px;
  margin-bottom: 22px;
  color: var(--muted);
  font-size: 0.96rem;
  line-height: 1.55;
}

.section-list {
  display: grid;
  gap: 8px;
  margin-top: auto;
}

.section-link {
  display: flex;
  width: 100%;
  align-items: center;
  gap: 12px;
  padding: 13px 10px;
  border: 0;
  border-top: 1px solid #e7eeeb;
  color: var(--ink);
  background: transparent;
  text-align: left;
  cursor: pointer;
  transition: background 180ms ease, padding 180ms ease;
}

.section-link:hover { padding-right: 6px; padding-left: 14px; background: #eef6fa; }
.section-link-placeholder { cursor: default; }
.section-link-placeholder:hover { padding-left: 10px; background: transparent; }
.section-link-icon { color: var(--role-color); }
.section-link-copy { display: grid; flex: 1; gap: 2px; }
.section-link-copy strong { font-size: 0.94rem; font-weight: 700; }
.section-link-copy small { color: var(--muted); font-size: 0.76rem; }
.section-arrow { color: #9aaba8; }

@media (max-width: 900px) {
  .portal-page { padding-top: 42px; }
  .role-grid { grid-template-columns: 1fr; }
  .role-panel { min-height: auto; }
  .role-description { min-height: auto; }
}

@media (max-width: 520px) {
  .portal-intro { align-items: flex-start; padding-bottom: 38px; }
  .intro-mark { width: 58px; height: 58px; }
  .intro-mark .v-icon { font-size: 32px !important; }
  .role-panel { padding: 28px 20px 14px; }
}
</style>