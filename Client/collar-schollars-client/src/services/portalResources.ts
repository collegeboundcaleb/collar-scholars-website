import { requireSupabase } from "@/lib/supabase";
import type { AppRole, PortalLink, PortalSection } from "@/types/app";

export interface PortalSectionInput {
  id?: string;
  slug: string;
  title: string;
  summary: string;
  body: string;
  visibility_roles: AppRole[];
  sort_order: number;
  published: boolean;
}

export interface PortalLinkInput {
  id?: string;
  section_id: string;
  title: string;
  url: string;
  description: string;
  sort_order: number;
}

export async function listPortalSections(): Promise<PortalSection[]> {
  const { data, error } = await requireSupabase()
    .from("portal_sections")
    .select("id,slug,title,summary,body,visibility_roles,sort_order,published")
    .order("sort_order")
    .order("title");
  if (error) throw error;
  return data as PortalSection[];
}

export async function listPortalLinks(sectionIds: string[]): Promise<PortalLink[]> {
  if (!sectionIds.length) return [];

  const { data, error } = await requireSupabase()
    .from("portal_links")
    .select("id,section_id,title,url,description,sort_order")
    .in("section_id", sectionIds)
    .order("sort_order")
    .order("title");
  if (error) throw error;
  return data as PortalLink[];
}

export async function savePortalSection(input: PortalSectionInput): Promise<void> {
  const client = requireSupabase();
  const { id, ...values } = input;
  const result = id
    ? await client
        .from("portal_sections")
        .update({ ...values, updated_at: new Date().toISOString() })
        .eq("id", id)
    : await client.from("portal_sections").insert(values);
  if (result.error) throw result.error;
}

export async function deletePortalSection(sectionId: string): Promise<void> {
  const { error } = await requireSupabase()
    .from("portal_sections")
    .delete()
    .eq("id", sectionId);
  if (error) throw error;
}

export async function savePortalLink(input: PortalLinkInput): Promise<void> {
  const client = requireSupabase();
  const { id, ...values } = input;
  const result = id
    ? await client
        .from("portal_links")
        .update({ ...values, updated_at: new Date().toISOString() })
        .eq("id", id)
    : await client.from("portal_links").insert(values);
  if (result.error) throw result.error;
}

export async function deletePortalLink(linkId: string): Promise<void> {
  const { error } = await requireSupabase().from("portal_links").delete().eq("id", linkId);
  if (error) throw error;
}
