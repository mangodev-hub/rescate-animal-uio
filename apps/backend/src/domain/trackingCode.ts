import crypto from "crypto";

// RF07 (HU07): código de seguimiento público.
// Se excluyen caracteres ambiguos al leerlos o dictarlos (0/O, 1/I/L).
const ALPHABET = "ABCDEFGHJKMNPQRSTUVWXYZ23456789";
export const TRACKING_CODE_LENGTH = 10;
export const TRACKING_CODE_PATTERN = /^[A-Z0-9]{8,10}$/;

export function generateTrackingCode(length = TRACKING_CODE_LENGTH): string {
  const bytes = crypto.randomBytes(length);
  let code = "";
  for (let i = 0; i < length; i++) {
    code += ALPHABET[bytes[i] % ALPHABET.length];
  }
  return code;
}

export function normalizeTrackingCode(raw: unknown): string | null {
  if (typeof raw !== "string") return null;
  const code = raw.trim().toUpperCase().replace(/[^A-Z0-9]/g, "");
  return TRACKING_CODE_PATTERN.test(code) ? code : null;
}
