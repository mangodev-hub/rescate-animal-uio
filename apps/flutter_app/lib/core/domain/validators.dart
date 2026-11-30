/// Reglas de formato compartidas por los casos de uso.
final emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// Política de contraseñas (igual que el backend: `domain/user.ts`).
const passwordMinLength = 8;

/// Devuelve el motivo por el que la contraseña no es válida, o `null`.
String? passwordPolicyError(String password) =>
    password.length < passwordMinLength
    ? 'La contraseña debe tener al menos $passwordMinLength caracteres.'
    : null;

/// RF01: rescatistas y fundaciones deben dar teléfono y zona de atención.
const contactDetailsRequiredMessage =
    'Para rescatistas y fundaciones el teléfono y la zona de atención son obligatorios.';

bool hasValidContactDetails(String? phone, String? coverageZone) =>
    (phone?.trim().length ?? 0) >= 7 && (coverageZone?.trim().length ?? 0) >= 3;
