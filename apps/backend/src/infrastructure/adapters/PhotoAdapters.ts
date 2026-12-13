import crypto from "crypto";
import fs from "fs/promises";
import path from "path";
import type { SupabaseClient } from "@supabase/supabase-js";
import type { PhotoStoragePort, StoredPhoto } from "../../application/ports/PhotoPorts";
import { UnavailableError } from "../../domain/errors";
import { MIME_BY_IMAGE_TYPE, type ImageType } from "../../domain/photo";

/**
 * RF02: fotos en Supabase Storage (bucket público `reportes`). El backend sube y borra
 * con la secret key; la app solo lee las URLs públicas.
 */
export class SupabasePhotoStorage implements PhotoStoragePort {
  constructor(
    private readonly client: SupabaseClient,
    private readonly bucket: string,
  ) {}

  async save(content: Buffer, type: ImageType): Promise<StoredPhoto> {
    const now = new Date();
    const month = String(now.getUTCMonth() + 1).padStart(2, "0");
    const objectPath = `${now.getUTCFullYear()}/${month}/${crypto.randomUUID()}.${type}`;
    const files = this.client.storage.from(this.bucket);

    const { error } = await files.upload(objectPath, content, {
      contentType: MIME_BY_IMAGE_TYPE[type],
      cacheControl: "31536000",
      upsert: false,
    });
    if (error) {
      console.error("Supabase Storage rechazó la foto:", error);
      throw new UnavailableError("No se pudo guardar la foto. Intenta de nuevo en unos segundos.");
    }
    return { url: files.getPublicUrl(objectPath).data.publicUrl, path: objectPath };
  }

  async remove(paths: string[]): Promise<void> {
    if (paths.length === 0) return;
    const { error } = await this.client.storage.from(this.bucket).remove(paths);
    if (error) throw new Error(`No se pudieron borrar fotos huérfanas: ${error.message}`);
  }
}

/**
 * Solo desarrollo: sin SUPABASE_SECRET_KEY las fotos se guardan en una carpeta local
 * servida en `/uploads`.
 */
export class LocalPhotoStorage implements PhotoStoragePort {
  constructor(private readonly directory: string) {}

  async save(content: Buffer, type: ImageType): Promise<StoredPhoto> {
    await fs.mkdir(this.directory, { recursive: true });
    const fileName = `report-${Date.now()}-${crypto.randomUUID().slice(0, 8)}.${type}`;
    await fs.writeFile(path.join(this.directory, fileName), content);
    // Ruta relativa: la app la completa con la URL del backend.
    return { url: `/uploads/${fileName}`, path: fileName };
  }

  async remove(paths: string[]): Promise<void> {
    await Promise.all(
      paths.map((file) =>
        fs.rm(path.join(this.directory, path.basename(file)), { force: true }),
      ),
    );
  }
}
