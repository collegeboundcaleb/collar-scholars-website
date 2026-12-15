import { onMounted, ref } from "vue";
import {
  defaultPublicPages,
  loadPublicPageContent,
} from "@/services/publicPageContent";
import type { PublicPageContent, PublicPageSlug } from "@/types/publicPages";

export function usePublicPageContent(slug: PublicPageSlug) {
  const content = ref<PublicPageContent>(structuredClone(defaultPublicPages[slug]));
  const errorMessage = ref("");

  onMounted(async () => {
    try {
      content.value = await loadPublicPageContent(slug);
    } catch (error) {
      errorMessage.value =
        error instanceof Error ? error.message : "Could not load the latest page content.";
    }
  });

  return { content, errorMessage };
}
