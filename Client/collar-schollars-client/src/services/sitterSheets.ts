import { requireSupabase } from "@/lib/supabase";

const bucketName = "sitter-sheets";
const fileName = "sitter-sheet.pdf";
const maxFileSize = 5 * 1024 * 1024;

function objectPath(dogId: string) {
  return `${dogId}/${fileName}`;
}

export async function listDogSitterSheetIds(dogIds: string[]): Promise<Set<string>> {
  if (!dogIds.length) return new Set();

  const storage = requireSupabase().storage.from(bucketName);
  const results = await Promise.all(
    dogIds.map(async (dogId) => {
      const { data, error } = await storage.list(dogId, { limit: 10 });
      if (error) throw error;
      return data.some((file) => file.name === fileName) ? dogId : null;
    }),
  );
  return new Set(results.filter((dogId): dogId is string => dogId !== null));
}

export async function uploadDogSitterSheet(dogId: string, file: File): Promise<void> {
  if (
    !file.name.toLowerCase().endsWith(".pdf") ||
    (file.type && file.type !== "application/pdf")
  ) {
    throw new Error("Choose a PDF sitter sheet.");
  }
  if (!file.size || file.size > maxFileSize) {
    throw new Error("The sitter sheet must be larger than 0 bytes and no more than 5 MB.");
  }

  const { error } = await requireSupabase()
    .storage.from(bucketName)
    .upload(objectPath(dogId), file, {
      cacheControl: "3600",
      contentType: "application/pdf",
      upsert: true,
    });
  if (error) throw error;
}

export async function downloadDogSitterSheet(dogId: string): Promise<Blob> {
  const { data, error } = await requireSupabase()
    .storage.from(bucketName)
    .download(objectPath(dogId));
  if (error) throw error;
  return data;
}
