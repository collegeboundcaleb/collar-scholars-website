import { createRouter, createWebHistory } from "vue-router";
import HomeView from "../views/public/HomeView.vue";
import InvolvedView from "../views/public/InvolvedView.vue";
import EventsView from "../views/public/EventsView.vue";
import RaisersView from "../views/public/RaisersView.vue";
import SupportView from "../views/public/SupportView.vue"; // 1. Import SupportView
import LoginView from "../views/public/LoginView.vue";
import AccessDeniedView from "../views/AccessDeniedView.vue";
import OfficerView from "../views/private/OfficerView.vue";
import PortalView from "../views/private/PortalView.vue";
import PortalResourceView from "../views/private/PortalResourceView.vue";
import PortalManageView from "../views/private/PortalManageView.vue";
import PublicContentManageView from "../views/private/PublicContentManageView.vue";
import DogFeedbackView from "../views/private/DogFeedbackView.vue";
import { authProfile, authUser, initializeAuth, refreshProfile } from "@/lib/auth";
import { isSupabaseConfigured } from "@/lib/supabase";
import type { AppRole } from "@/types/app";

declare module "vue-router" {
  interface RouteMeta {
    roles?: AppRole[];
  }
}

const router = createRouter({
  history: createWebHistory(import.meta.env.BASE_URL),
  scrollBehavior(_to, _from, savedPosition) {
    return savedPosition ?? { top: 0 };
  },
  routes: [
    { path: "/", name: "home", component: HomeView },
    { path: "/involved", name: "involved", component: InvolvedView },
    { path: "/events", name: "events", component: EventsView },
    { path: "/raisers", name: "raisers", component: RaisersView },
    { path: "/support", name: "support", component: SupportView }, // 2. Add the route
    { path: "/login", name: "login", component: LoginView },
    { path: "/access-denied", name: "access-denied", component: AccessDeniedView },
    {
      path: "/portal",
      name: "portal",
      component: PortalView,
      meta: { roles: ["master", "raiser", "sitter", "member"] },
    },
    {
      path: "/portal/resources/:slug",
      name: "portal-resource",
      component: PortalResourceView,
      meta: { roles: ["master", "raiser", "sitter", "member"] },
    },
    {
      path: "/portal/manage",
      name: "portal-manage",
      component: PortalManageView,
      meta: { roles: ["master"] },
    },
    {
      path: "/portal/manage-public",
      name: "public-content-manage",
      component: PublicContentManageView,
      meta: { roles: ["master"] },
    },
    {
      path: "/sitter-signup",
      name: "sitter-signup",
      component: () => import("../views/private/SitterSignUp.vue"),
      meta: { roles: ["master", "raiser", "sitter"] },
    },
    {
      path: "/dogs/:dogId?",
      name: "dog-feedback",
      component: DogFeedbackView,
      meta: { roles: ["master", "raiser"] },
    },
    {
      path: "/officer",
      name: "officer",
      component: OfficerView,
      meta: { roles: ["master"] },
    },
  ],
});

router.beforeEach(async (to) => {
  if (!to.meta.roles) return true;

  if (!isSupabaseConfigured) {
    return { name: "login", query: { redirect: to.fullPath, configuration: "missing" } };
  }

  try {
    await initializeAuth();
    await refreshProfile();
  } catch {
    return { name: "access-denied" };
  }

  if (!authUser.value) {
    return { name: "login", query: { redirect: to.fullPath } };
  }
  if (!authProfile.value) return { name: "access-denied" };

  const allowedRoles = to.meta.roles;
  if (!allowedRoles.includes(authProfile.value.role)) return { name: "access-denied" };
  return true;
});

export default router;
