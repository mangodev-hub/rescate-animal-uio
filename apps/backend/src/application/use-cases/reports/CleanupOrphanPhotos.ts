import type { PhotoStoragePort, PhotoUploadRepositoryPort } from "../../ports/PhotoPorts";

/**
 * Borra del almacenamiento las fotos que se subieron pero nunca llegaron a un
 * reporte (el usuario cambió de foto o abandonó el flujo). Lo ejecuta el servidor
 * periódicamente.
 */
export class CleanupOrphanPhotos {
  constructor(
    private readonly uploads: PhotoUploadRepositoryPort,
    private readonly storage: PhotoStoragePort,
    private readonly now: () => Date = () => new Date(),
  ) {}

  async execute(batchSize = 100): Promise<{ removed: number }> {
    const expired = await this.uploads.listExpiredPending(this.now(), batchSize);
    if (expired.length === 0) return { removed: 0 };
    await this.storage.remove(expired.map((upload) => upload.storagePath));
    await this.uploads.deleteMany(expired.map((upload) => upload.id));
    return { removed: expired.length };
  }
}
