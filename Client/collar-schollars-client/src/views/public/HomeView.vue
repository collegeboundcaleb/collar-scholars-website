<script setup lang="ts">
// 1. Import the background and about pictures
import groupPic from '../../assets/images/groupPicture.jpg'
import aboutPic from '../../assets/images/about-pic.png'
</script>

<template>
  <div>
    <!-- 2. Bind the hero background image -->
    <v-img
      :src="groupPic"
      cover
      position="center 35%"
      class="d-flex align-center justify-center text-center text-white hero-bg"
      height="95vh"
      gradient="to bottom, rgba(0,0,0,.2), rgba(0,0,0,.4)"
    >
      <v-container>
        <!-- FIX 1: Removed text-md-h1 and text-h2. Added a custom 'hero-title' class -->
        <h1 class="hero-title font-weight-black text-shadow mb-4 serif-font">
          Collar Scholars at the University of Arkansas
        </h1>
        <p class="text-md-h4 text-h5 text-shadow-light mb-8 text-grey-lighten-2">
          Join us in raising service dogs and changing lives—one paw at a time!
        </p>

        <div class="d-flex justify-center flex-wrap gap-6 mt-12">
          <v-btn
            color="#FFD166"
            size="x-large"
            rounded="pill"
            class="hero-cta font-weight-bold mx-2 mb-3"
            to="/involved"
          >
            Get Involved
          </v-btn>
          <v-btn
            color="#FFD166"
            size="x-large"
            rounded="pill"
            class="hero-cta font-weight-bold mx-2 mb-3"
            to="/support"
          >
            Support
          </v-btn>
        </div>
      </v-container>
    </v-img>

    <!-- About Section -->
    <v-container id="about" class="py-16">
      <!-- FIX 2: Changed mb-10 to mb-4 to close the gap between the header and the text below it -->
      <h2 class="about-title text-h2 text-left mb-4 font-weight-black">About Us</h2>
      <v-row align="center" justify="start" class="about-row px-0">
        <v-col cols="12" md="7" class="text-left px-0 pr-md-6">
          <p
            class="about-copy text-h6 text-grey-darken-3 font-weight-regular line-height-relaxed"
          >
            Collar Scholars at the University of Arkansas is a registered student organization
            dedicated to raising and preparing future service dogs in partnership with Canine
            Companions, a nonprofit leader in service dog training. Our mission is to give students
            an opportunity to become puppy raisers, puppy sitters and general members. It also
            allows students to earn community service and to help educate the college community on
            service dogs and proper etiquette around them. Our club provides students the unique
            opportunity to be directly involved in the early development of these incredible dogs.
            Members can serve as Puppy Raisers, who nurture and teach foundational skills to the
            puppies before they advance to professional training; Puppy Sitters, who support Raisers
            by caring for the dogs when needed; or General Members, who participate in events, learn
            about service dog training, and contribute to our mission. Together, we aim to create a
            positive impact on the lives of individuals who rely on service dogs for independence
            and companionship.
          </p>
        </v-col>
        <v-col cols="12" md="5" class="text-center pl-md-6">
          <!-- 3. Bind the About picture -->
          <v-img
            :src="aboutPic"
            alt="Profile picture"
            max-width="900"
            class="about-image rounded-xl mx-auto elevation-4"
          ></v-img>
        </v-col>
      </v-row>
    </v-container>
  </div>
</template>

<style scoped>
.hero-bg {
  min-height: min(760px, calc(100svh - 76px));
  box-shadow: inset 0 0 150px rgba(8, 24, 42, 0.58);
}

.text-shadow {
  text-shadow: 0 3px 22px rgba(0, 0, 0, 0.44);
}

.text-shadow-light {
  text-shadow: 0 2px 12px rgba(0, 0, 0, 0.48);
}

.line-height-relaxed {
  line-height: 1.75;
}

.about-title {
  position: relative;
  width: fit-content;
  margin-bottom: 20px !important;
  color: var(--color-heading);
  letter-spacing: -0.04em;
}

.about-title::after {
  display: block;
  width: 54px;
  height: 4px;
  margin-top: 14px;
  content: '';
  background: var(--color-cta);
  border-radius: 999px;
}

.serif-font {
  font-family: Inter, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif !important;
}

.about-copy {
  max-width: 700px;
  color: var(--color-text) !important;
  font-size: clamp(1rem, 1.35vw, 1.12rem) !important;
}

.about-image {
  width: 100%;
  overflow: hidden;
  border: 1px solid rgba(20, 43, 69, 0.08);
  box-shadow: var(--color-shadow) !important;
}

.hero-title {
  max-width: 960px;
  margin-right: auto;
  margin-left: auto;
  font-size: clamp(2.8rem, 7vw, 5.3rem);
  letter-spacing: -0.055em;
  line-height: 1.02;
}

.hero-cta {
  color: var(--color-heading) !important;
  background: var(--color-cta) !important;
  box-shadow: 0 10px 24px rgba(20, 43, 69, 0.18) !important;
}

.hero-cta:hover {
  background: var(--color-cta-hover) !important;
}

.about-row {
  row-gap: 32px;
}

@media (max-width: 600px) {
  .hero-bg {
    min-height: 660px !important;
    height: calc(100svh - 76px) !important;
  }

  .hero-title {
    font-size: clamp(2.5rem, 12vw, 3.8rem);
  }

  .about-row {
    padding-right: 4px !important;
    padding-left: 4px !important;
  }
}
</style>
