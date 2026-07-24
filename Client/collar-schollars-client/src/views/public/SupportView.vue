<script setup lang="ts">
// Explicitly import the image so Vite bundles it correctly
import donateImage from "../../assets/images/donateImageStash.png";
</script>

<template>
  <div class="support-bg py-16 d-flex align-center" style="min-height: 85vh">
    <v-container>
      <v-row align="center" justify="center" class="gap-4">
        <!-- Text and Donation Links Card -->
        <v-col cols="12" md="5" class="d-flex justify-center">
          <v-card
            class="pa-8 pa-md-10 rounded-xl elevation-4 text-center border-card"
            max-width="500"
          >
            <h2 class="text-h3 font-weight-bold mb-4" style="color: #333">
              Support Collar Scholars Canine Companions
            </h2>

            <p class="text-body-1 text-grey-darken-3 mb-8 line-height-relaxed">
              Your donation helps us raise and train service dogs that transform lives.
              Every contribution ensures proper care, training, and support for these
              incredible animals.
            </p>

            <!-- Donation Buttons -->
            <div class="d-flex flex-wrap justify-center gap-3">
              <v-btn
                color="#4a90e2"
                size="large"
                rounded="lg"
                class="text-white text-none font-weight-bold px-6 elevation-2"
              >
                Venmo
              </v-btn>

              <v-btn
                href="https://www.amazon.com/hz/wishlist/ls/1J00TEEIHV1PI?ref_=wl_share"
                target="_blank"
                color="#4a90e2"
                size="large"
                rounded="lg"
                class="text-white text-none font-weight-bold px-6 elevation-2"
              >
                Amazon
              </v-btn>

              <v-btn
                href="https://www.bonfire.com/store/collarscholarsuark/"
                target="_blank"
                color="#4a90e2"
                size="large"
                rounded="lg"
                class="text-white text-none font-weight-bold px-6 elevation-2"
              >
                Bonfire
              </v-btn>
            </div>
          </v-card>
        </v-col>

        <!-- Image Side -->
        <v-col cols="12" md="6" class="d-flex justify-center mt-6 mt-md-0">
          <v-img
            :src="donateImage"
            alt="Service dog in training"
            max-width="500"
            class="rounded-xl elevation-3"
          ></v-img>
        </v-col>
      </v-row>
    </v-container>
  </div>
</template>

<style scoped>
/* Background gradient matching your original CSS */
.support-bg {
  background: linear-gradient(135deg, #dbeeff, #ffffff);
}

.border-card {
  border: 2px solid #e0e0e0;
}

.line-height-relaxed {
  line-height: 1.6;
}

/* Helper for button spacing */
.gap-3 {
  gap: 12px;
}
.gap-4 {
  gap: 24px;
}
</style>
