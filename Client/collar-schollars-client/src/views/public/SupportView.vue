<script setup lang="ts">
// Explicitly import the image so Vite bundles it correctly
import donateImage from "../../assets/images/donateImageStash.png";
</script>

<template>
  <div class="support-bg py-16 d-flex align-center">
    <v-container>
      <v-row align="center" justify="center" class="support-row">
        <!-- Text and Donation Links Card -->
        <v-col cols="12" md="6" class="d-flex justify-center text-side">
          <v-card
            class="support-card pa-7 pa-md-10 rounded-xl text-center border-card"
            max-width="600"
          >
            <p class="eyebrow">Help make more good days possible</p>
            <h1 class="text-h3 font-weight-bold mb-4 support-title">
              Support Collar Scholars Canine Companions
            </h1>

            <p class="support-copy text-body-1 mb-8 line-height-relaxed">
              Your donation helps us raise and train service dogs that transform lives.
              Every contribution ensures proper care, training, and support for these
              incredible animals.
            </p>

            <!-- Donation Buttons -->
            <div class="d-flex flex-wrap justify-center gap-3">
              <v-btn
                href="https://www.amazon.com/hz/wishlist/ls/1J00TEEIHV1PI?ref_=wl_share"
                target="_blank"
                rel="noopener noreferrer"
                color="#1762a8"
                size="large"
                rounded="lg"
                class="donation-btn text-white text-none font-weight-bold px-6"
              >
                Amazon
              </v-btn>

              <v-btn
                href="https://www.bonfire.com/store/collarscholarsuark/"
                target="_blank"
                rel="noopener noreferrer"
                color="#1762a8"
                size="large"
                rounded="lg"
                class="donation-btn text-white text-none font-weight-bold px-6"
              >
                Bonfire
              </v-btn>
            </div>
          </v-card>
        </v-col>

        <!-- Image Side -->
        <v-col cols="12" md="6" class="d-flex justify-center mt-6 mt-md-0 image-side">
          <v-img
            :src="donateImage"
            alt="Service dog in training"
            max-width="540"
            class="support-image rounded-xl"
          ></v-img>
        </v-col>
      </v-row>
    </v-container>
  </div>
</template>

<style scoped>
.support-bg {
  min-height: 85vh;
  background:
    radial-gradient(ellipse at 10% 12%, rgba(244, 201, 93, 0.18), transparent 28rem),
    linear-gradient(145deg, #f3f7fc, #ffffff 58%, #edf5f5);
}

.border-card {
  border: 1px solid var(--color-border);
  background: rgba(255, 255, 255, 0.94);
  box-shadow: var(--color-shadow);
}

.support-row {
  gap: 24px;
}

.line-height-relaxed {
  line-height: 1.75;
}

.eyebrow {
  margin-bottom: 12px;
  color: var(--color-accent);
  font-size: 0.78rem;
  font-weight: 750;
  letter-spacing: 0.12em;
  text-transform: uppercase;
}

.support-title {
  color: var(--color-heading);
  letter-spacing: -0.045em;
  line-height: 1.12;
}

.support-copy {
  color: var(--color-muted);
}

.donation-btn {
  min-height: 48px;
  border-radius: 999px;
  box-shadow: 0 8px 18px rgba(23, 98, 168, 0.18);
}

.support-image {
  width: 100%;
  overflow: hidden;
  border: 1px solid rgba(20, 43, 69, 0.08);
  box-shadow: var(--color-shadow);
}

@media (min-width: 960px) {
  .text-side .border-card {
    width: 100%;
  }

  .image-side {
    padding-left: 12px;
  }
}

@media (max-width: 600px) {
  .support-bg {
    padding-top: 48px !important;
    padding-bottom: 48px !important;
  }

  .support-title {
    font-size: 2rem !important;
  }
}
</style>
