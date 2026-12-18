import { requireSupabase } from "@/lib/supabase";
import type { AppRole, Dog, ManagedDog } from "@/types/app";

export interface RaiserProfileOption {
  user_id: string;
  email: string;
  display_name: string;
}

export async function listRaiserProfiles(): Promise<RaiserProfileOption[]> {
  const { data, error } = await requireSupabase()
    .from("profiles")
    .select("user_id,email,display_name")
    .eq("role", "raiser")
    .order("display_name");
  if (error) throw error;
  return data as RaiserProfileOption[];
}

export async function listDogsForSitting(role: AppRole, userId: string): Promise<Dog[]> {
  const client = requireSupabase();
  if (role === "master" || role === "sitter") {
    const { data, error } = await client
      .from("dogs")
      .select("id,name,active")
      .eq("active", true)
      .order("name");
    if (error) throw error;
    return data as Dog[];
  }

  const { data: assignmentData, error: assignmentError } = await client
    .from("dog_raisers")
    .select("dog_id")
    .eq("user_id", userId);
  if (assignmentError) throw assignmentError;
  const dogIds = assignmentData.map((assignment) => assignment.dog_id);
  if (!dogIds.length) return [];

  const { data, error } = await client
    .from("dogs")
    .select("id,name,active")
    .in("id", dogIds)
    .eq("active", true)
    .order("name");
  if (error) throw error;
  return data as Dog[];
}

export async function listManagedDogs(): Promise<ManagedDog[]> {
  const client = requireSupabase();
  const { data: dogData, error: dogError } = await client
    .from("dogs")
    .select("id,name,active")
    .order("name");
  if (dogError) throw dogError;
  const dogs = dogData as Dog[];
  if (!dogs.length) return [];

  const { data: assignmentData, error: assignmentError } = await client
    .from("dog_raisers")
    .select("dog_id,user_id")
    .in("dog_id", dogs.map((dog) => dog.id));
  if (assignmentError) throw assignmentError;

  const assignmentsByDog = new Map<string, string[]>();
  for (const assignment of assignmentData) {
    const userIds = assignmentsByDog.get(assignment.dog_id) ?? [];
    userIds.push(assignment.user_id);
    assignmentsByDog.set(assignment.dog_id, userIds);
  }

  return dogs.map((dog) => ({
    ...dog,
    raiser_user_ids: assignmentsByDog.get(dog.id) ?? [],
  }));
}

export async function listDogsForFeedback(role: AppRole, userId: string): Promise<Dog[]> {
  const client = requireSupabase();
  if (role === "master") {
    const { data, error } = await client
      .from("dogs")
      .select("id,name,active")
      .order("name");
    if (error) throw error;
    return data as Dog[];
  }

  const { data: assignmentData, error: assignmentError } = await client
    .from("dog_raisers")
    .select("dog_id")
    .eq("user_id", userId);
  if (assignmentError) throw assignmentError;
  const dogIds = assignmentData.map((assignment) => assignment.dog_id);
  if (!dogIds.length) return [];

  const { data, error } = await client
    .from("dogs")
    .select("id,name,active")
    .in("id", dogIds)
    .order("name");
  if (error) throw error;
  return data as Dog[];
}

export async function saveManagedDog(input: {
  id: string | null;
  name: string;
  active: boolean;
  raiserUserIds: string[];
}) {
  const { error } = await requireSupabase().rpc("save_managed_dog", {
    p_dog_id: input.id,
    p_name: input.name.trim(),
    p_active: input.active,
    p_raiser_user_ids: input.raiserUserIds,
  });
  if (error) throw error;
}
