<template>
  <div class="events-page-bg py-16">
    <v-container>
      <!-- Glassmorphism Card Wrapper -->
      <v-card
        class="mx-auto pa-4 pa-md-8 rounded-xl elevation-6 custom-blur"
        max-width="1000"
      >
        <!-- Header Text -->
        <div class="text-center mb-8">
          <h2 class="text-h3 font-weight-bold mb-4" style="color: #003366">
            Upcoming Events
          </h2>
          <p
            class="text-body-1 text-md-h6 text-grey-darken-3 font-weight-regular line-height-relaxed mx-auto"
            style="max-width: 800px"
          >
            Stay in the loop with everything Collar Scholars — from meetings to puppy
            socials to volunteer opportunities. Our live calendar has all the good stuff.
          </p>
        </div>

        <!-- Google Calendar Embed -->
        <div class="calendar-container rounded-xl overflow-hidden">
          <iframe
            src="https://calendar.google.com/calendar/embed?src=sponsor.collarscholarsuark%40gmail.com&ctz=America%2FChicago"
            class="w-100"
            height="600"
            frameborder="0"
            scrolling="no"
            title="Collar Scholars Event Calendar"
          ></iframe>
        </div>
      </v-card>
    </v-container>
  </div>
</template>

<style scoped>
/* Background Gradient */
.events-page-bg {
  background: linear-gradient(135deg, #dbeeff, #ffffff);
  min-height: 85vh;
  display: flex;
  align-items: center;
}

/* Glass effect for the card */
.custom-blur {
  background: rgba(255, 255, 255, 0.75) !important;
  backdrop-filter: blur(12px);
  border: 2px solid rgba(255, 255, 255, 0.4);
}

/* Calendar Container Styling & Hover Effect */
.calendar-container {
  border: 3px solid #4a90e2;
  box-shadow: 0 4px 24px rgba(74, 144, 226, 0.3);
  transition: transform 0.3s ease, box-shadow 0.3s ease;
}

.calendar-container:hover {
  transform: scale(1.01);
  box-shadow: 0 6px 28px rgba(74, 144, 226, 0.4);
}

.line-height-relaxed {
  line-height: 1.6;
}
</style>
