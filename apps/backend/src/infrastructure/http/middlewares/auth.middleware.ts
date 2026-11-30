import crypto from "crypto";
import type { NextFunction, Request, Response } from "express";
import type { AccessTokenVerifierPort, SessionClaims } from "../../../application/ports/SecurityPorts";
import type { UserRepositoryPort } from "../../../application/ports/UserRepositoryPort";
import { RESCUER_ROLES, isVerifiedRescuer } from "../../../domain/user";

export interface AuthRequest extends Request {
  user?: SessionClaims;
}

const bearerToken = (req: Request): string | null => {
  const header = req.headers.authorization;
  return header?.startsWith("Bearer ") ? header.slice("Bearer ".length).trim() || null : null;
};

/**
 * Identifica a quien sube fotos y reporta: su usuario (normal o anónimo) o, sin
 * sesión, un hash de su IP (no se guarda la IP en claro).
 */
export const requesterKey = (req: AuthRequest): string =>
  req.user
    ? `user:${req.user.sub}`
    : `ip:${crypto.createHash("sha256").update(req.ip ?? "desconocida").digest("hex").slice(0, 32)}`;

/**
 * Middlewares de autenticación y autorización (RF01). El JWT lo emite Supabase Auth;
 * el rol y el estado se leen SIEMPRE del perfil actual: si el administrador retira una
 * verificación, el rescatista pierde el acceso de inmediato aunque su JWT siga vigente.
 */
export function createAuthMiddlewares(verifier: AccessTokenVerifierPort, users: UserRepositoryPort) {
  /** Valida el token y carga el perfil. `null` si el token no es válido o no hay perfil. */
  const resolve = async (token: string): Promise<SessionClaims | null> => {
    const identity = await verifier.verify(token);
    if (!identity) return null;
    const profile = await users.findById(identity.sub);
    if (!profile) return null;
    return {
      sub: profile.id,
      email: profile.email ?? identity.email,
      role: profile.role,
      status: profile.status,
      isAnonymous: identity.isAnonymous || profile.isAnonymous,
    };
  };

  /** Exige un JWT válido de Supabase (sesión normal o anónima). */
  const authenticateJWT = async (req: AuthRequest, res: Response, next: NextFunction) => {
    const token = bearerToken(req);
    if (!token) {
      res.status(401).json({ error: "No autenticado. Token JWT requerido." });
      return;
    }
    const claims = await resolve(token);
    if (!claims) {
      res.status(401).json({ error: "Tu sesión expiró o no es válida. Inicia sesión de nuevo." });
      return;
    }
    req.user = claims;
    next();
  };

  /** Adjunta el usuario si el token es válido; si no, continúa sin sesión (RF02). */
  const optionalAuth = async (req: AuthRequest, _res: Response, next: NextFunction) => {
    const token = bearerToken(req);
    const claims = token ? await resolve(token) : null;
    if (claims) req.user = claims;
    next();
  };

  /** Rutas que requieren una cuenta registrada (no una sesión anónima). */
  const requireRegistered = (req: AuthRequest, res: Response, next: NextFunction) => {
    if (!req.user || req.user.isAnonymous) {
      res.status(403).json({ error: "Necesitas una cuenta registrada para esta acción." });
      return;
    }
    next();
  };

  /** Solo un ADMIN activo puede verificar cuentas de rescatistas y fundaciones. */
  const requireAdmin = (req: AuthRequest, res: Response, next: NextFunction) => {
    if (req.user?.role !== "ADMIN" || req.user.status !== "ACTIVO" || req.user.isAnonymous) {
      res.status(403).json({ error: "Acceso denegado: se requiere rol de Administrador." });
      return;
    }
    next();
  };

  /** RF01 (CA04): panel de rescate solo para rescatistas/fundaciones verificados (o ADMIN). */
  const requireVerifiedRescuer = (req: AuthRequest, res: Response, next: NextFunction) => {
    const user = req.user;
    if (!user || user.isAnonymous || !RESCUER_ROLES.includes(user.role)) {
      res.status(403).json({ error: "Acceso denegado: Se requiere rol de Rescatista o Fundación." });
      return;
    }
    if (!isVerifiedRescuer(user)) {
      res.status(403).json({
        error:
          "Cuenta en estado PENDIENTE DE VERIFICACIÓN. No puede acceder al panel de rescate hasta ser verificada.",
        status: user.status,
      });
      return;
    }
    next();
  };

  return { authenticateJWT, optionalAuth, requireRegistered, requireAdmin, requireVerifiedRescuer };
}

export type AuthMiddlewares = ReturnType<typeof createAuthMiddlewares>;
