<script setup lang="ts">
import PublicPageActions from "@/components/common/PublicPageActions.vue";
import { usePublicPageContent } from "@/composables/usePublicPageContent";

const { content, errorMessage } = usePublicPageContent("involved");
</script>

<template>
  <div class="background-wrapper py-16">
    <v-container class="custom-container">
      <header class="page-intro">
        <p class="eyebrow">{{ content.eyebrow }}</p>
        <h1 class="page-title">{{ content.title }}</h1>
        <p class="page-description">{{ content.description }}</p>
      </header>

      <v-alert v-if="errorMessage" type="warning" variant="tonal" class="mb-6">
        The latest page content could not be loaded. Showing the saved default content.
        {{ errorMessage }}
      </v-alert>

      <div class="card-grid">
        <v-card
          v-for="section in content.sections"
          :key="section.id"
          class="custom-card"
          elevation="0"
          hover
        >
          <div class="card-interior">
            <h2 class="card-title">{{ section.title }}</h2>
            <p class="card-text">{{ section.body }}</p>
            <PublicPageActions :buttons="section.buttons" />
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

.card-interior :deep(.page-actions) {
  justify-content: flex-start;
  margin-top: auto;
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