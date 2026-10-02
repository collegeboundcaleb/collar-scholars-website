import { createRouter, createWebHistory } from "vue-router";
import HomeView from "../views/public/HomeView.vue";
import InvolvedView from "../views/public/InvolvedView.vue";
import EventsView from "../views/public/EventsView.vue";
import RaisersView from "../views/public/RaisersView.vue";
import SupportView from "../views/public/SupportView.vue"; // 1. Import SupportView

const router = createRouter({
  history: createWebHistory(import.meta.env.BASE_URL),
  scrollBehavior() {
    return { top: 0 };
  },
  routes: [
    { path: "/", name: "home", component: HomeView },
    { path: "/involved", name: "involved", component: InvolvedView },
    { path: "/events", name: "events", component: EventsView },
    { path: "/raisers", name: "raisers", component: RaisersView },
    { path: "/support", name: "support", component: SupportView }, // 2. Add the route
    { path: "/portal", name: "portal", component: () => import("../views/private/PortalView.vue") },
    { path: "/sitter-signup", name: "sitter-signup", component: () => import("../views/private/SitterSignUp.vue") },
    { path: "/raiser-signup", name: "raiser-signup", component: () => import("../views/private/RaiserSignUp.vue") },
  ],
});

export default router;
