import type { ImageType } from "../../domain/photo";

export interface StoredPhoto {
  /** URL pública con la que se muestra la foto. */
  url: string;
  /** Ruta dentro del almacenamiento (para borrarla si nunca se usa). */
  path: string;
}

/** RF02: almacenamiento de las fotos de los reportes (Supabase Storage). */
export interface PhotoStoragePort {
  save(content: Buffer, type: ImageType): Promise<StoredPhoto>;
  remove(paths: string[]): Promise<void>;
}

/** Foto subida y analizada por la IA, a la espera de convertirse en reporte. */
export interface PhotoUpload {
  id: string;
  photoUrl: string;
  storagePath: string;
  uploaderKey: string;
  uploaderId: string | null;
  isAnimalDetected: boolean;
  confidence: number;
  detectedLabel: string;
  createdAt: Date;
  expiresAt: Date;
  consumedAt: Date | null;
  reportId: string | null;
}

export type NewPhotoUpload = Omit<PhotoUpload, "id" | "createdAt" | "consumedAt" | "reportId">;

/**
 * RF02/RF03: registro de fotos subidas. El resultado de la IA queda en el servidor
 * para que el cliente no pueda falsificar `verificationStatus` al crear el reporte,
 * y sirve para limitar subidas y limpiar fotos huérfanas.
 */
export interface PhotoUploadRepositoryPort {
  record(upload: NewPhotoUpload): Promise<PhotoUpload>;
  findByUrl(photoUrl: string): Promise<PhotoUpload | null>;
  /** Fotos aún sin reporte que subió esta persona desde `since`. */
  countPendingSince(uploaderKey: string, since: Date): Promise<number>;
  /**
   * Reserva la foto para un reporte de forma atómica: solo una petición gana aunque
   * lleguen dos a la vez (doble toque en «Enviar»). `null` si ya se usó o expiró.
   */
  claim(photoUrl: string, now: Date): Promise<PhotoUpload | null>;
  /** Deshace `claim` si la creación del reporte falló. */
  release(photoUrl: string): Promise<void>;
  attachReport(photoUrl: string, reportId: string): Promise<void>;
  /** Fotos que nunca llegaron a un reporte y ya expiraron. */
  listExpiredPending(now: Date, limit: number): Promise<PhotoUpload[]>;
  deleteMany(ids: string[]): Promise<void>;
  /** Traspasa las fotos pendientes de una sesión anónima a la cuenta registrada. */
  reassignUploader(fromUserId: string, toUserId: string): Promise<void>;
}
