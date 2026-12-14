<script setup lang="ts">
import { onMounted, ref } from "vue";
import RaiserCard from "@/components/raisers/RaiserCard.vue";
import { listPublicRaiserCards } from "@/services/raiserCards";
import type { RaiserCard as RaiserCardType } from "@/types/app";
import { isSupabaseConfigured } from "@/lib/supabase";

const cards = ref<RaiserCardType[]>([]);
const loading = ref(true);
const errorMessage = ref("");
const categories = ["current", "alumni"] as const;

async function loadCards() {
  loading.value = true;
  errorMessage.value = "";
  try {
    cards.value = await listPublicRaiserCards();
  } catch (error) {
    errorMessage.value =
      error instanceof Error ? error.message : "Could not load the raiser directory.";
  } finally {
    loading.value = false;
  }
}

onMounted(() => {
  void loadCards();
});
</script>

<template>
  <div>
    <v-container fluid class="intro-bg py-16 text-center">
      <v-container max-width="900">
        <p class="eyebrow">Good dogs, great people</p>
        <h1 class="text-h2 font-weight-black mb-6">Our Raisers</h1>
        <p class="text-h6 line-height-relaxed mb-8">
          Puppy Raisers are the heart of Collar Scholars, playing a pivotal role in shaping
          future service dogs in partnership with Canine Companions. They welcome a puppy
          into their lives, build foundational skills, and help each dog grow into a
          confident companion ready for professional training.
        </p>
        <div class="d-flex justify-center flex-wrap gap-4">
          <v-btn
            href="https://docs.google.com/document/d/e/2PACX-1vTIiqVCmZ7e9D9r7-KlI8I1TuUf_AbeOPQnsMxrBPCDt8ZOI84R887PofgisEgeC4I4CDIqrOR1dYQn/pub"
            target="_blank"
            rel="noopener noreferrer"
            size="large"
            class="raiser-cta raiser-apply-btn"
          >
            Become a raiser
          </v-btn>
          <v-btn to="/support" size="large" class="raiser-cta raiser-support-btn">
            Support our raisers
          </v-btn>
        </div>
      </v-container>
    </v-container>

    <v-container class="raisers-list py-16" max-width="1200">
      <v-alert v-if="!isSupabaseConfigured" type="warning" variant="tonal" class="mb-8">
        The public directory is ready to connect. Configure Supabase to load the managed cards.
      </v-alert>
      <v-alert v-else-if="errorMessage" type="error" variant="tonal" class="mb-8">
        {{ errorMessage }}
        <v-btn variant="text" class="ml-2" @click="loadCards">Try again</v-btn>
      </v-alert>
      <div v-if="loading" class="directory-state">Loading raiser cards…</div>

      <template v-else>
        <section v-for="category in categories" :key="category">
          <h2 class="section-title text-h3 text-center font-weight-bold mb-12">
            {{ category === "current" ? "Current Raisers" : "Alumni" }}
          </h2>
          <v-row v-if="cards.some((card) => card.category === category)" justify="center">
            <v-col
              v-for="card in cards.filter((item) => item.category === category)"
              :key="card.id"
              cols="12"
              sm="6"
              md="4"
              class="d-flex justify-center mb-5"
            >
              <RaiserCard :raiser="card" />
            </v-col>
          </v-row>
          <p v-else-if="isSupabaseConfigured && !errorMessage" class="directory-state">
            No {{ category === "current" ? "current raisers" : "alumni" }} have been added yet.
          </p>
        </section>
      </template>
    </v-container>
  </div>
</template>

<style scoped>
.intro-bg {
  background:
    radial-gradient(ellipse at 85% 0%, rgba(244, 201, 93, 0.2), transparent 28rem),
    linear-gradient(145deg, #edf4fb, #ffffff 68%);
}

.eyebrow {
  margin-bottom: 10px;
  color: var(--color-accent);
  font-size: 0.78rem;
  font-weight: 750;
  letter-spacing: 0.12em;
  text-transform: uppercase;
}

.intro-bg h1 {
  color: var(--color-heading) !important;
  letter-spacing: -0.05em;
}

.intro-bg p:not(.eyebrow) {
  max-width: 760px;
  margin-right: auto;
  margin-left: auto;
  color: var(--color-muted) !important;
}

.line-height-relaxed {
  line-height: 1.75;
}

.gap-4 {
  gap: 16px;
}

.raiser-cta {
  min-height: 50px;
  padding: 0 24px;
  border-radius: 999px;
  font-weight: 700;
  letter-spacing: 0;
  text-transform: none;
}

.raiser-apply-btn {
  color: var(--color-heading) !important;
  background: var(--color-cta) !important;
}

.raiser-apply-btn:hover {
  background: var(--color-cta-hover) !important;
}

.raiser-support-btn {
  color: #fff !important;
  background: var(--color-accent) !important;
}

.raisers-list {
  max-width: 1200px;
}

.raisers-list section + section {
  margin-top: 40px;
  padding-top: 48px;
  border-top: 1px solid var(--color-border);
}

.section-title {
  color: var(--color-heading);
  letter-spacing: -0.04em;
}

.directory-state {
  padding: 28px 16px;
  color: var(--color-muted);
  text-align: center;
}
</style>
