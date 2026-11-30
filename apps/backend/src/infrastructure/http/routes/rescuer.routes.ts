import { Router } from "express";
import type { AuthMiddlewares, AuthRequest } from "../middlewares/auth.middleware";
import type { UseCases } from "../useCases";

/**
 * Panel de rescate. Todas las rutas exigen `authenticateJWT` + `requireVerifiedRescuer`
 * (Skill 2 · security-auditor): un rescatista PENDIENTE_VERIFICACION recibe 403.
 */
export function rescuerRoutes(uc: UseCases, auth: AuthMiddlewares): Router {
  const router = Router();
  router.use(auth.authenticateJWT, auth.requireVerifiedRescuer);

  router.get("/reports", async (req, res) => {
    res.json(await uc.listRescuerReports.execute({ filter: req.query.filter }));
  });

  // RF08: avance del ciclo de vida con nota pública.
  router.patch("/reports/:id/status", async (req: AuthRequest, res) => {
    res.json(
      await uc.updateCaseStatus.execute({
        reportId: String(req.params.id),
        status: req.body?.status,
        note: req.body?.note,
        authorId: req.user!.sub,
      }),
    );
  });

  // RF03: descarte de reportes (motivo por defecto «no es un animal»).
  router.patch("/reports/:id/discard", async (req: AuthRequest, res) => {
    res.json(
      await uc.discardReport.execute({
        reportId: String(req.params.id),
        reason: req.body?.reason,
        authorId: req.user!.sub,
      }),
    );
  });

  return router;
}

/** RF01: verificación de rescatistas y fundaciones (solo ADMIN activo). */
export function adminRoutes(uc: UseCases, auth: AuthMiddlewares): Router {
  const router = Router();
  router.use(auth.authenticateJWT, auth.requireAdmin);

  router.get("/accounts", async (req, res) => {
    res.json(await uc.listManagedAccounts.execute({ status: req.query.status }));
  });

  router.patch("/accounts/:id/status", async (req, res) => {
    res.json(
      await uc.changeAccountVerification.execute({
        accountId: String(req.params.id),
        status: req.body?.status,
      }),
    );
  });

  return router;
}
