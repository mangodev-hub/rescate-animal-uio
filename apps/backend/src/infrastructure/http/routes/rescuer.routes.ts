import { Router } from "express";
import type { AuthMiddlewares, AuthRequest } from "../middlewares/auth.middleware";
import type { UseCases } from "../useCases";

/**
 * Panel de rescate (HU09–HU11). Todas las rutas exigen `authenticateJWT` +
 * `requireVerifiedRescuer` (Skill 2 · security-auditor): un rescatista
 * PENDIENTE_VERIFICACION recibe HTTP 403.
 */
export function rescuerRoutes(uc: UseCases, auth: AuthMiddlewares): Router {
  const router = Router();
  router.use(auth.authenticateJWT, auth.requireVerifiedRescuer);

  router.get("/reports", async (req: AuthRequest, res) => {
    res.json(
      await uc.listRescuerReports.execute({
        filter: req.query.filter,
        requesterId: req.user!.sub,
        lat: req.query.lat,
        lng: req.query.lng,
      }),
    );
  });

  // HU11: asignarse un caso abierto.
  router.patch("/reports/:id/assign", async (req: AuthRequest, res) => {
    res.json(
      await uc.assignCase.execute({
        reportId: String(req.params.id),
        rescuerId: req.user!.sub,
      }),
    );
  });

  // HU11: registrar una nota de bitácora sin cambiar el estado.
  router.post("/reports/:id/notes", async (req: AuthRequest, res) => {
    res.status(201).json(
      await uc.addCaseNote.execute({
        reportId: String(req.params.id),
        note: req.body?.note,
        authorId: req.user!.sub,
      }),
    );
  });

  // RF08 / HU11: avance del ciclo de vida con nota pública.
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

  // RF03 / HU11: descarte de reportes (motivo por defecto «no es un animal»).
  router.patch("/reports/:id/discard", async (req: AuthRequest, res) => {
    res.json(
      await uc.discardReport.execute({
        reportId: String(req.params.id),
        reason: req.body?.reason,
        authorId: req.user!.sub,
      }),
    );
  });

  // HU10: revisión, unión o descarte de posibles duplicados.
  router.get("/duplicates", async (_req, res) => {
    res.json(await uc.listDuplicatePairs.execute());
  });

  router.post("/duplicates/merge", async (req: AuthRequest, res) => {
    res.json(
      await uc.mergeDuplicateReports.execute({
        duplicateId: req.body?.duplicateId,
        targetId: req.body?.targetId,
        authorId: req.user!.sub,
      }),
    );
  });

  router.post("/duplicates/dismiss", async (req: AuthRequest, res) => {
    res.json(
      await uc.dismissDuplicatePair.execute({
        reportAId: req.body?.reportAId,
        reportBId: req.body?.reportBId,
        userId: req.user!.sub,
      }),
    );
  });

  return router;
}

/**
 * Administración (RF01 / HU12 / HU13): verificación, gestión de roles, indicadores
 * operativos y parametrización de umbrales (solo ADMIN activo).
 */
export function adminRoutes(uc: UseCases, auth: AuthMiddlewares): Router {
  const router = Router();
  router.use(auth.authenticateJWT, auth.requireAdmin);

  router.get("/accounts", async (req, res) => {
    res.json(
      await uc.listManagedAccounts.execute({
        status: req.query.status,
        role: req.query.role,
        includeAll: req.query.includeAll,
      }),
    );
  });

  router.patch("/accounts/:id/status", async (req, res) => {
    res.json(
      await uc.changeAccountVerification.execute({
        accountId: String(req.params.id),
        status: req.body?.status,
      }),
    );
  });

  router.patch("/accounts/:id/role", async (req: AuthRequest, res) => {
    res.json(
      await uc.updateAccountRole.execute({
        accountId: String(req.params.id),
        role: req.body?.role,
        adminId: req.user!.sub,
      }),
    );
  });

  router.get("/metrics", async (_req, res) => {
    res.set("Cache-Control", "no-store");
    res.json(await uc.getOperationalMetrics.execute());
  });

  router.get("/config", async (_req, res) => {
    res.set("Cache-Control", "no-store");
    res.json(await uc.getSystemConfig.execute());
  });

  router.patch("/config", async (req: AuthRequest, res) => {
    res.json(
      await uc.updateSystemConfig.execute({
        patch: (req.body ?? {}) as Record<string, unknown>,
        adminId: req.user!.sub,
      }),
    );
  });

  return router;
}
