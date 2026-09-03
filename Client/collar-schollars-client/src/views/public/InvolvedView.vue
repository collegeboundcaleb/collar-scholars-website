<script setup lang="ts">
// Data array containing all the card details from the original HTML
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
    link: "/events", // Internal router link
    isExternal: false,
  },
  {
    title: "Puppy Sit",
    text:
      "Puppy sitting is a crucial part of our mission. Learn how to become one today!",
    btnText: "Learn More",
    link:
      "https://docs.google.com/document/d/e/2PACX-1vTWU4g14gqqQQwBDOa5q3T2_B9u77ZFJoaaiFVtjbPbuaBwmnY7kp8vGdfR3pUuR9pKXVWp9zw97CXy/pub",
    isExternal: true,
  },
  {
    title: "Become a Puppy Raiser",
    text: "Join the core of our mission in becomming a puppy raiser!",
    btnText: "Learn More",
    link:
      "https://docs.google.com/document/d/e/2PACX-1vTIiqVCmZ7e9D9r7-KlI8I1TuUf_AbeOPQnsMxrBPCDt8ZOI84R887PofgisEgeC4I4CDIqrOR1dYQn/pub",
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
    link: "/support", // Internal router link
    isExternal: false,
  },
];
</script>

<template>
  <!-- Background wrapper -->
  <div
    style="background: linear-gradient(135deg, #f5faff, #ffffff); min-height: 85vh"
    class="py-16"
  >
    <v-container class="involvement-container">
      <v-row class="involvement-grid">
        <!-- Loop through our data array to generate the responsive grid -->
        <v-col
          v-for="(option, index) in involvementOptions"
          :key="index"
          cols="12"
          sm="6"
          md="6"
          lg="3"
          class="d-flex"
        >
          <!-- v-card with hover effect replacing the custom info-container -->
          <v-card
            class="involvement-card d-flex flex-column w-100 rounded-xl pa-4"
            elevation="2"
            hover
          >
            <v-card-title
              class="text-h6 font-weight-bold text-wrap"
              style="color: #003d80"
            >
              {{ option.title }}
            </v-card-title>

            <v-card-text
              class="text-body-1 text-grey-darken-3 flex-grow-1 mt-2 line-height-relaxed"
            >
              {{ option.text }}
            </v-card-text>

            <v-card-actions class="pa-4">
              <!-- Dynamically render an external link (href) or internal Vue route (to) -->
              <v-btn
                :href="option.isExternal ? option.link : undefined"
                :to="!option.isExternal ? option.link : undefined"
                :target="option.isExternal ? '_blank' : undefined"
                color="#0053ba"
                variant="flat"
                class="text-none font-weight-bold rounded-lg px-6"
              >
                {{ option.btnText }}
              </v-btn>
            </v-card-actions>
          </v-card>
        </v-col>
      </v-row>
    </v-container>
  </div>
</template>

<style scoped>
.involvement-container {
  max-width: 1500px !important;
}

.involvement-grid {
  row-gap: 24px;
}

.involvement-card {
  min-height: 240px;
}

.line-height-relaxed {
  line-height: 1.6;
}
</style>