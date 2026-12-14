<script setup lang="ts">
const involvementOptions = [
  {
    title: "Join the Club",
    text: "Become a member and get hands-on with our raising program.",
    btnText: "View Hogsync",
    link: "https://hogsync.uark.edu/csua/home/",
    isExternal: true,
  },
  {
    title: "Attend an Event",
    text: "See when our next event is and how you can attend!",
    btnText: "Learn More",
    link: "/events",
    isExternal: false,
  },
  {
    title: "Puppy Sit",
    text: "Puppy sitting is a crucial part of our mission. Learn how to become one today!",
    btnText: "Learn More",
    link: "https://docs.google.com/document/d/e/2PACX-1vTWU4g14gqqQQwBDOa5q3T2_B9u77ZFJoaaiFVtjbPbuaBwmnY7kp8vGdfR3pUuR9pKXVWp9zw97CXy/pub",
    isExternal: true,
  },
  {
    title: "Become a Puppy Raiser",
    text: "Join the core of our mission in becomming a puppy raiser!",
    btnText: "Learn More",
    link: "https://docs.google.com/document/d/e/2PACX-1vTIiqVCmZ7e9D9r7-KlI8I1TuUf_AbeOPQnsMxrBPCDt8ZOI84R887PofgisEgeC4I4CDIqrOR1dYQn/pub",
    isExternal: true,
  },
  {
    title: "Canine Companions",
    text: "Learn more about Canine Companions and their mission!",
    btnText: "Learn More",
    link: "https://canine.org/",
    isExternal: true,
  },
  {
    title: "Join our Chapter",
    text: "Get involved locally by joining the Diamond Chapter of Canine Companions!",
    btnText: "Join",
    link: "https://canine.org/location/south-central/chapter/diamond-volunteer-chapter/",
    isExternal: true,
  },
  {
    title: "Join our Region",
    text: "Learn more about the South Central Region of Canine Companions!",
    btnText: "Join",
    link: "https://canine.org/location/south-central/",
    isExternal: true,
  },
  {
    title: "Donate",
    text: "Support our mission directly through donations to the club!",
    btnText: "Donate",
    link: "/support",
    isExternal: false,
  },
];
</script>

<template>
  <div class="background-wrapper py-16">
    <v-container class="custom-container">
      <header class="page-intro">
        <p class="eyebrow">Make a difference, one paw at a time</p>
        <h1 class="page-title">Find your place in the pack</h1>
        <p class="page-description">
          Whether you have a little time or a lot to give, there’s a meaningful way to help
          future service dogs and the people they’ll serve.
        </p>
      </header>

      <div class="card-grid">
        <v-card
          v-for="option in involvementOptions"
          :key="option.title"
          class="custom-card"
          elevation="0"
          hover
        >
          <div class="card-interior">
            <h3 class="card-title">
              {{ option.title }}
            </h3>

            <p class="card-text">
              {{ option.text }}
            </p>

            <div class="mt-auto">
              <v-btn
                :href="option.isExternal ? option.link : undefined"
                :to="!option.isExternal ? option.link : undefined"
                :target="option.isExternal ? '_blank' : undefined"
                class="card-btn"
                :class="{ 'external-btn': option.isExternal }"
                :rel="option.isExternal ? 'noopener noreferrer' : undefined"
                :variant="option.title === 'Donate' ? 'flat' : 'text'"
              >
                {{ option.btnText }}
              </v-btn>
            </div>
          </div>
        </v-card>

      </div>
    </v-container>
  </div>
</template>

<style scoped>
.background-wrapper {
  min-height: 85vh;
  background:
    radial-gradient(ellipse at 90% 0%, rgba(244, 201, 93, 0.13), transparent 34rem),
    var(--color-background);
}

.custom-container {
  max-width: 1180px !important;
  padding: 0 24px;
}

.page-intro {
  max-width: 760px;
  margin: 0 auto 46px;
  text-align: center;
}

.eyebrow {
  margin: 0 0 12px;
  color: var(--color-accent);
  font-size: 0.78rem;
  font-weight: 750;
  letter-spacing: 0.13em;
  text-transform: uppercase;
}

.page-title {
  margin: 0;
  color: var(--color-heading);
  font-size: clamp(2.2rem, 5vw, 3.65rem);
  font-weight: 800;
  letter-spacing: -0.055em;
  line-height: 1.08;
}

.page-description {
  max-width: 650px;
  margin: 16px auto 0;
  color: var(--color-muted);
  font-size: 1.08rem;
  line-height: 1.75;
}

.card-grid {
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  gap: 20px;
  align-items: stretch;
}

.custom-card {
  overflow: hidden;
  border: 1px solid var(--color-border);
  border-radius: 18px !important;
  background: var(--color-background-soft);
  box-shadow: 0 4px 16px rgba(20, 43, 69, 0.035) !important;
  transition:
    transform 180ms ease,
    box-shadow 180ms ease,
    border-color 180ms ease;
}

.custom-card:hover {
  transform: translateY(-4px);
  border-color: rgba(23, 98, 168, 0.32);
  box-shadow: var(--color-shadow) !important;
}

.card-interior {
  padding: 26px;
  display: flex;
  flex-direction: column;
  height: 100%;
  min-height: 236px;
  text-align: left;
}

.card-title {
  margin: 0 0 10px;
  color: var(--color-heading);
  font-size: 1.25rem;
  font-weight: 750;
  letter-spacing: -0.025em;
  line-height: 1.3;
}

.card-text {
  margin: 0 0 20px;
  color: var(--color-muted);
  font-size: 0.97rem;
  line-height: 1.65;
}

.card-btn {
  min-width: 0 !important;
  min-height: 40px !important;
  margin-top: auto;
  padding: 0 14px !important;
  border-radius: 999px !important;
  color: var(--color-accent) !important;
  font-size: 0.91rem !important;
  font-weight: 700 !important;
  letter-spacing: 0 !important;
  text-transform: none !important;
}

.card-btn:hover {
  background: rgba(23, 98, 168, 0.08) !important;
}

.card-btn.external-btn::after {
  content: "↗";
  margin-left: 7px;
  font-size: 0.95em;
}

.card-btn.external-btn:hover {
  background: rgba(23, 98, 168, 0.08) !important;
}

.card-btn:deep(.v-btn__content) {
  white-space: normal;
}

.card-btn.v-btn--variant-flat {
  color: var(--color-heading) !important;
  background: var(--color-cta) !important;
}

.card-btn.v-btn--variant-flat:hover {
  background: var(--color-cta-hover) !important;
}

@media (max-width: 900px) {
  .card-grid {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
}

@media (max-width: 520px) {
  .background-wrapper {
    padding-top: 52px !important;
    padding-bottom: 56px !important;
  }

  .custom-container {
    padding: 0 18px;
  }

  .page-intro {
    margin-bottom: 30px;
  }

  .page-description {
    font-size: 1rem;
  }

  .card-grid {
    grid-template-columns: 1fr;
  }

  .card-interior {
    min-height: 200px;
    padding: 23px;
  }
}
</style>