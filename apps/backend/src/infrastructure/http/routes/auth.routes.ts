import { Router } from "express";
import type { AuthMiddlewares, AuthRequest } from "../middlewares/auth.middleware";
import type { RateLimiters } from "../rateLimiters";
import type { UseCases } from "../useCases";

/**
 * RF01: el registro, el inicio de sesión (correo, Google, Facebook), la verificación
 * del correo y la recuperación de contraseña los hace la app directamente con
 * Supabase Auth. El backend expone el perfil de la app (rol y verificación).
 */
export function authRoutes(uc: UseCases, auth: AuthMiddlewares, limits: RateLimiters): Router {
  const router = Router();

  router.get("/me", auth.authenticateJWT, async (req: AuthRequest, res) => {
    res.set("Cache-Control", "no-store");
    res.json(await uc.getCurrentProfile.execute(req.user!.sub));
  });

  // Primer ingreso con Google/Facebook: elegir rol (y teléfono/zona si es rescatista).
  router.post(
    "/profile",
    limits.auth,
    auth.authenticateJWT,
    auth.requireRegistered,
    async (req: AuthRequest, res) => {
      res.json(
        await uc.completeProfile.execute({
          userId: req.user!.sub,
          role: req.body?.role,
          phone: req.body?.phone,
          coverageZone: req.body?.coverageZone,
          name: req.body?.name,
        }),
      );
    },
  );

  router.delete(
    "/me",
    limits.auth,
    auth.authenticateJWT,
    auth.requireRegistered,
    async (req: AuthRequest, res) => {
      res.set("Cache-Control", "no-store");
      res.json(await uc.deleteMyAccount.execute(req.user!.sub));
    },
  );

  return router;
}
