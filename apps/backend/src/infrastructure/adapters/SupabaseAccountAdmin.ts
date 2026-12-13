import type { SupabaseClient } from "@supabase/supabase-js";
import type { AccountAdminPort } from "../../application/ports/SecurityPorts";
import { NotFoundError, UnavailableError } from "../../domain/errors";

/**
 * Adaptador de administración de identidad usando la API Admin de Supabase
 * (`SUPABASE_SECRET_KEY`). Solo se usa en el backend, nunca en el cliente.
 */
export class SupabaseAccountAdmin implements AccountAdminPort {
  constructor(private readonly supabase: SupabaseClient) {}

  async deleteUser(userId: string): Promise<void> {
    const { error } = await this.supabase.auth.admin.deleteUser(userId);
    if (!error) return;
    if (error.status === 404) {
      throw new NotFoundError("La cuenta no existe.");
    }
    throw new UnavailableError(
      "No se pudo eliminar la cuenta en el servicio de autenticación. Intenta de nuevo.",
    );
  }
}

/** Fallback explícito para desarrollo sin `SUPABASE_SECRET_KEY`. */
export class UnconfiguredAccountAdmin implements AccountAdminPort {
  async deleteUser(): Promise<void> {
    throw new UnavailableError(
      "La eliminación de cuentas requiere configurar SUPABASE_SECRET_KEY en el servidor.",
    );
  }
}
