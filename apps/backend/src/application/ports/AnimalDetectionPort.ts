export interface AnimalDetectionResult {
  hasAnimal: boolean;
  confidence: number;
  label: string;
}

export interface AnimalDetectionPort {
  detectAnimal(
    fileBuffer: Buffer,
    originalName: string,
    mimeType: string,
  ): Promise<AnimalDetectionResult>;
}
