<script setup lang="ts">
// 1. Import the background and about pictures
import groupPic from "../../assets/images/groupPicture.jpg";
import aboutPic from "../../assets/images/about-pic.png";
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
        <h1 class="text-md-h2 text-h3 font-weight-black text-shadow mb-4">
          Collar Scholars at the University of Arkansas
        </h1>
        <p class="text-md-h5 text-h6 text-shadow-light mb-8 text-grey-lighten-2">
          Join us in raising service dogs and changing lives—one paw at a time!
        </p>

        <div class="d-flex justify-center flex-wrap gap-6 mt-12">
          <v-btn
            color="#FFD166"
            size="x-large"
            rounded="pill"
            class="text-black font-weight-bold mx-2 mb-3 elevation-4"
            to="/involved"
          >
            Get Involved
          </v-btn>
          <v-btn
            color="#FFD166"
            size="x-large"
            rounded="pill"
            class="text-black font-weight-bold mx-2 mb-3 elevation-4"
            to="/support"
          >
            Support
          </v-btn>
        </div>
      </v-container>
    </v-img>

    <!-- About Section -->
    <v-container id="about" class="py-16">
      <h2 class="about-title text-h2 text-left mb-10 font-weight-black">About Us</h2>
      <v-row align="center" justify="start" class="about-row px-0">
        <v-col cols="12" md="7" class="text-center text-md-left px-0 pr-md-6">
          <p
            class="about-copy text-h6 text-grey-darken-3 font-weight-regular line-height-relaxed mx-auto"
          >
            Collar Scholars at the University of Arkansas is a registered student
            organization dedicated to raising and preparing future service dogs in
            partnership with Canine Companions, a nonprofit leader in service dog
            training. Our mission is to give students an opportunity to become puppy
            raisers, puppy sitters and general members. It also allows students to earn
            community service and to help educate the college community on service dogs
            and proper etiquette around them. Our club provides students the unique
            opportunity to be directly involved in the early development of these
            incredible dogs. Members can serve as Puppy Raisers, who nurture and teach
            foundational skills to the puppies before they advance to professional
            training; Puppy Sitters, who support Raisers by caring for the dogs when
            needed; or General Members, who participate in events, learn about service dog
            training, and contribute to our mission. Together, we aim to create a positive
            impact on the lives of individuals who rely on service dogs for independence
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
/* Keep your existing scoped styles here */
.hero-bg {
  box-shadow: inset 0 0 150px rgba(0, 0, 0, 0.6);
}
.text-shadow {
  text-shadow: 2px 2px 10px rgba(0, 0, 0, 0.7);
}
.text-shadow-light {
  text-shadow: 1px 1px 6px rgba(0, 0, 0, 0.6);
}
.line-height-relaxed {
  line-height: 1.6;
}
.about-title {
  position: relative;
  width: fit-content;
  letter-spacing: 0.02em;
}
.about-title::after {
  display: block;
  width: 4rem;
  height: 0.3rem;
  margin-top: 0.5rem;
  content: '';
  background-color: #ffd166;
  border-radius: 0.2rem;
}
.about-copy {
  max-width: 960px;
}
.about-image {
  width: 100%;
}
@media (min-width: 960px) {
  .about-image {
    width: 115%;
    max-width: none;
  }
}
</style>

