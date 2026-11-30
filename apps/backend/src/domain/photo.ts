// RF02 (HU02): solo se aceptan fotos JPEG o PNG. El tipo se decide por la firma
// real del archivo («magic bytes»), no por el `Content-Type` que declara el cliente.

export type ImageType = "jpg" | "png";

export const MAX_PHOTO_BYTES = 8 * 1024 * 1024;

const PNG_SIGNATURE = [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a];

export function detectImageType(bytes: Uint8Array): ImageType | null {
  if (bytes.length >= 3 && bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff) {
    return "jpg";
  }
  if (bytes.length >= PNG_SIGNATURE.length && PNG_SIGNATURE.every((b, i) => bytes[i] === b)) {
    return "png";
  }
  return null;
}

export const MIME_BY_IMAGE_TYPE: Record<ImageType, string> = {
  jpg: "image/jpeg",
  png: "image/png",
};
