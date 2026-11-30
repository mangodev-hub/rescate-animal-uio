import { createRemoteJWKSet, jwtVerify } from "jose";
import type { AccessTokenVerifierPort, VerifiedIdentity } from "../../application/ports/SecurityPorts";
import { UnavailableError } from "../../domain/errors";

/** Errores de `jose` que indican que no se pudieron obtener las claves (no un token inválido). */
const JWKS_UNAVAILABLE = new Set(["ERR_JWKS_TIMEOUT", "ERR_JWKS_INVALID"]);

/**
 * RF01: verifica los access tokens de Supabase Auth con las claves públicas del
 * proyecto (JWKS, firma ES256). No hace falta compartir ningún secreto con el backend;
 * `jose` guarda las claves en caché y las renueva si Supabase las rota.
 */
export class SupabaseJwtVerifier implements AccessTokenVerifierPort {
  private readonly issuer: string;
  private readonly jwks: ReturnType<typeof createRemoteJWKSet>;

  constructor(supabaseUrl: string) {
    this.issuer = `${supabaseUrl.replace(/\/+$/, "")}/auth/v1`;
    this.jwks = createRemoteJWKSet(new URL(`${this.issuer}/.well-known/jwks.json`), {
      timeoutDuration: 5_000,
      cooldownDuration: 30_000,
    });
  }

  async verify(token: string): Promise<VerifiedIdentity | null> {
    try {
      const { payload } = await jwtVerify(token, this.jwks, {
        issuer: this.issuer,
        audience: "authenticated",
        // Solo claves asimétricas del proyecto (rechaza p. ej. la anon key HS256).
        algorithms: ["ES256", "RS256", "EdDSA"],
      });
      if (typeof payload.sub !== "string" || !payload.sub) return null;
      return {
        sub: payload.sub,
        email: typeof payload.email === "string" && payload.email ? payload.email.toLowerCase() : null,
        isAnonymous: payload.is_anonymous === true,
      };
    } catch (error) {
      const code = (error as { code?: unknown })?.code;
      // Token vencido, mal formado, mal firmado, con otro algoritmo o de otro proyecto.
      if (typeof code === "string" && /^ERR_(JW|JOSE)/.test(code) && !JWKS_UNAVAILABLE.has(code)) {
        return null;
      }
      // Sin conexión con Supabase: no se trata como sesión inválida (evita cerrar sesiones).
      console.error("No se pudieron obtener las claves públicas de Supabase:", error);
      throw new UnavailableError("No se pudo validar tu sesión en este momento. Intenta de nuevo.");
    }
  }
}
