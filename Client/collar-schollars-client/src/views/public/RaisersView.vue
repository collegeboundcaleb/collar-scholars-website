<script setup lang="ts">
import RaiserCard from "@/components/raisers/RaiserCard.vue";
import type { Raiser } from "../../types/raisers.ts";

// Explicit Image Imports for Vite
import yangImg from "../../assets/images/yangProfile.jpg";
import tikiImg from "../../assets/images/tikiProfile.jpg";
import rainbowImg from "../../assets/images/rainbowProfile.jpg";
import stashImg from "../../assets/images/stashProfile.jpg";
import chiaImg from "../../assets/images/chiaProfile.jpg";
import fleurImg from "../../assets/images/fleurProfile.png";
import carinaImg from "../../assets/images/carinaProfile.jpg";
import klancyImg from "../../assets/images/klancyProfile.jpg";
import ollieImg from "../../assets/images/ollieProfile.png";
import rocketImg from "../../assets/images/rocketProfile.png";
import defaultDogImg from "../../assets/images/caninecompanionslogo.png"; // Fallback for new dogs

const currentRaisers: Raiser[] = [
  {
    id: "tiki",
    raisersName: "Deni",
    dogName: "Tiki",
    dateStr: "Began Raising October, 2025",
    bio:
      "Meet Tiki! Raised by Deni, this golden-coated dynamo is defined by her radiant confidence and boundless energy. She approaches every training challenge and new adventure with a fearless, enthusiastic spirit.",
    imageSrc: tikiImg,
    instagramLink: "https://www.instagram.com/tikivtails/",
    facebookLink:
      "https://www.facebook.com/people/Canine-Companions-Collar-Scholars-at-UARK/61557774277922/?_rdr",
  },
  {
    id: "yang",
    raisersName: "Raiden",
    dogName: "Yang",
    dateStr: "Began Raising January, 2026",
    bio:
      "Meet Raiden and future service dog Yang! Yang is a young, bright girl with boundless energy and a zest for life. Under Raiden's dedicated guidance, this spirited pup is channeling all that youthful enthusiasm into learning her foundational commands and experiencing new environments.",
    imageSrc: yangImg,
    instagramLink: "https://www.instagram.com/servicedogbill/",
    facebookLink:
      "https://www.facebook.com/people/Canine-Companions-Collar-Scholars-at-UARK/61557774277922/?_rdr",
  },
  {
    id: "cyrus",
    raisersName: "Megan, Amelia",
    dogName: "Cyrus",
    dateStr: "Began Raising 2026",
    bio:
      "Meet Megan, Amelia, and future service dog Cyrus! They are building Cyrus's confidence through foundational training, new experiences, and plenty of care as he grows toward his future as a service dog.",
    imageSrc: defaultDogImg,
    facebookLink:
      "https://www.facebook.com/people/Canine-Companions-Collar-Scholars-at-UARK/61557774277922/?_rdr",
  },
  {
    id: "koi",
    raisersName: "Caleb & Abby",
    dogName: "Koi",
    dateStr: "Began Raising May, 2026",
    bio:
      "Meet Koi! Caleb and Abby's newest future service dog. Koi is currently working hard on mastering foundational skills, exploring new environments, and bringing a lot of joy to their puppy raising journey.",
    imageSrc: defaultDogImg, // Update this once you add Koi's image to the assets folder
    facebookLink:
      "https://www.facebook.com/people/Canine-Companions-Collar-Scholars-at-UARK/61557774277922/?_rdr",
    // Just add Koi's Instagram link here once the handle is finalized!
  },
  {
    id: "nordic",
    raisersName: "Ivy",
    dogName: "Nordic",
    dateStr: "Began Raising 2026",
    bio:
      "Meet Ivy and future service dog Nordic! Together they are working on foundational skills, exploring new environments, and preparing Nordic for a future of purposeful work.",
    imageSrc: defaultDogImg,
    facebookLink:
      "https://www.facebook.com/people/Canine-Companions-Collar-Scholars-at-UARK/61557774277922/?_rdr",
  },
];

const alumniRaisers: Raiser[] = [
  {
    id: "stash",
    raisersName: "Caleb & Abby",
    dogName: "Stash",
    dateStr: "Matriculated May, 2026",
    bio:
      "Stash embraced life with gusto, whether romping on walks or crunching on ice cubes. After being raised with boundless energy by Caleb and Abby, Stash has officially matriculated and taken the next big step in his professional journey!",
    imageSrc: stashImg,
    instagramLink: "https://www.instagram.com/stashanddash_/",
    facebookLink:
      "https://www.facebook.com/people/Canine-Companions-Collar-Scholars-at-UARK/61557774277922/?_rdr",
  },
  {
    id: "rainbow",
    raisersName: "Lily",
    dogName: "Rainbow",
    dateStr: "Selected as a Breeder",
    bio:
      "Rainbow was selected as a breeder for Canine Companions, an exciting recognition of her health, temperament, and potential to help shape future generations of service dogs.",
    imageSrc: rainbowImg,
    instagramLink: "https://www.instagram.com/impactfulservice/",
    facebookLink:
      "https://www.facebook.com/people/Canine-Companions-Collar-Scholars-at-UARK/61557774277922/?_rdr",
  },
  {
    id: "chia",
    raisersName: "Sydney & Whitaker",
    dogName: "Chia",
    dateStr: "Began Prison Program May, 2025",
    bio:
      "Meet Chia! Co-raised by Sydney and Whitaker, this social butterfly has officially entered professional training. After building her foundational skills in the prison training program, Chia is now taking the next big step.",
    imageSrc: chiaImg,
    instagramLink: "https://www.instagram.com/purposefulpups_/",
    facebookLink:
      "https://www.facebook.com/people/Canine-Companions-Collar-Scholars-at-UARK/61557774277922/?_rdr",
  },
  {
    id: "fleur",
    raisersName: "Lily",
    dogName: "Fleur",
    dateStr: "Matriculated November, 2025",
    bio:
      "Meet Fleur! Raised by Lily, Fleur has successfully matriculated into professional training to refine her advanced skills. This high-energy dog is famous for her intense toy motivation and love of chasing frisbees.",
    imageSrc: fleurImg,
    instagramLink: "https://www.instagram.com/impactfulservice/",
    facebookLink:
      "https://www.facebook.com/people/Canine-Companions-Collar-Scholars-at-UARK/61557774277922/?_rdr",
  },
  {
    id: "carina",
    raisersName: "Whitaker",
    dogName: "Carina",
    dateStr: "Matriculated May, 2025",
    bio:
      "Carina is now training with Pacific Coast Canines, where she is thriving in her preparation to become a detection dog.",
    imageSrc: carinaImg,
    instagramLink: "https://www.instagram.com/purposefulpups_/",
    facebookLink:
      "https://www.facebook.com/people/Canine-Companions-Collar-Scholars-at-UARK/61557774277922/?_rdr",
  },
  {
    id: "klancy",
    raisersName: "Lily",
    dogName: "Klancy",
    dateStr: "Graduated May, 2025",
    bio:
      "We're incredibly proud to announce that Klancy has now graduated professional training and is making a profound impact, working as a dedicated facility dog in a courthouse.",
    imageSrc: klancyImg,
    instagramLink: "https://www.instagram.com/impactfulservice/",
    facebookLink:
      "https://www.facebook.com/people/Canine-Companions-Collar-Scholars-at-UARK/61557774277922/?_rdr",
  },
  {
    id: "ollie",
    raisersName: "Lily",
    dogName: "Ollie",
    dateStr: "Matriculated August, 2023",
    bio:
      "We're thrilled to share that Ollie is now a valued breeder for Canine Companions, having already brought two beautiful litters into the world.",
    imageSrc: ollieImg,
    instagramLink: "https://www.instagram.com/impactfulservice/",
    facebookLink:
      "https://www.facebook.com/people/Canine-Companions-Collar-Scholars-at-UARK/61557774277922/?_rdr",
  },
  {
    id: "rocket",
    raisersName: "Lily",
    dogName: "Rocket",
    dateStr: "Matriculated February, 2023",
    bio:
      "Rocket was a truly special dog for our club as our very first Canine Companions pup. He now enjoys life to the fullest as a beloved family pet.",
    imageSrc: rocketImg,
    instagramLink: "https://www.instagram.com/impactfulservice/",
    facebookLink:
      "https://www.facebook.com/people/Canine-Companions-Collar-Scholars-at-UARK/61557774277922/?_rdr",
  },
];
</script>

<template>
  <div>
    <!-- Intro Section -->
    <v-container fluid class="intro-bg py-16 text-center">
      <v-container max-width="900">
        <h1 class="text-h2 font-weight-black mb-6 text-grey-darken-4">Raisers</h1>
        <p class="text-h6 text-grey-darken-2 line-height-relaxed mb-8">
          Puppy Raisers are the heart of Collar Scholars, playing a pivotal role in
          shaping the future of service dogs in partnership with Canine Companions, a
          renowned non-profit organization that provides expertly bred puppies and
          comprehensive training resources. These dedicated members welcome a puppy into
          their lives for 12–18 months, offering love, care, and consistent training to
          instill foundational skills and behaviors. Raisers teach the puppies basic
          commands, expose them to diverse environments, and ensure they grow into
          confident, well-mannered dogs ready to transition to professional training with
          Canine Companions.
        </p>
        <div class="d-flex justify-center flex-wrap gap-4">
          <v-btn
            href="https://docs.google.com/document/d/e/2PACX-1vTIiqVCmZ7e9D9r7-KlI8I1TuUf_AbeOPQnsMxrBPCDt8ZOI84R887PofgisEgeC4I4CDIqrOR1dYQn/pub"
            target="_blank"
            color="#FFD166"
            size="x-large"
            rounded="pill"
            class="text-black font-weight-bold px-8"
          >
            Become a Raiser!
          </v-btn>
          <v-btn
            to="/support"
            color="#0052cc"
            size="x-large"
            rounded="pill"
            class="text-white font-weight-bold px-8"
          >
            Support our Raisers
          </v-btn>
        </div>
      </v-container>
    </v-container>

    <!-- Current Raisers Grid -->
    <v-container class="py-16" max-width="1200">
      <h2 class="text-h3 text-center font-weight-bold mb-12">Current Raisers</h2>
      <v-row justify="center">
        <v-col
          v-for="raiser in currentRaisers"
          :key="raiser.id"
          cols="12"
          sm="6"
          md="4"
          lg="4"
          class="d-flex justify-center"
        >
          <RaiserCard :raiser="raiser" />
        </v-col>
      </v-row>
    </v-container>

    <!-- Alumni Raisers Grid -->
    <v-container class="py-16" max-width="1200">
      <h2 class="text-h3 text-center font-weight-bold mb-12">Alumni</h2>
      <v-row justify="center">
        <v-col
          v-for="raiser in alumniRaisers"
          :key="raiser.id"
          cols="12"
          sm="6"
          md="4"
          lg="4"
          class="d-flex justify-center"
        >
          <RaiserCard :raiser="raiser" />
        </v-col>
      </v-row>
    </v-container>
  </div>
</template>

<style scoped>
.intro-bg {
  background: linear-gradient(135deg, #dbeeff, #ffffff);
}
.line-height-relaxed {
  line-height: 1.6;
}
.gap-4 {
  gap: 16px;
}
</style>
