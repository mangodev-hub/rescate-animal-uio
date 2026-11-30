import { Router, type NextFunction, type Request, type Response } from "express";
import multer from "multer";
import { ValidationError } from "../../../domain/errors";
import { MAX_PHOTO_BYTES } from "../../../domain/photo";
import { requesterKey, type AuthMiddlewares, type AuthRequest } from "../middlewares/auth.middleware";
import type { RateLimiters } from "../rateLimiters";
import type { UseCases } from "../useCases";

const ALLOWED_MIME_TYPES = ["image/jpeg", "image/png", "image/jpg"];

// RF02: solo JPEG/PNG de hasta 8 MB (videos y otros formatos se rechazan con 400).
const upload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: MAX_PHOTO_BYTES, files: 1 },
  fileFilter: (_req, file, cb) => {
    if (ALLOWED_MIME_TYPES.includes(file.mimetype)) cb(null, true);
    else cb(new ValidationError("Tipo de archivo no permitido. Solo se permiten imágenes JPEG y PNG."));
  },
});

const singlePhoto = (req: Request, res: Response, next: NextFunction) =>
  upload.single("photo")(req, res, (err: unknown) => next(err));

/** RF02–RF08: flujo público de reporte y consulta por código. */
export function reportRoutes(uc: UseCases, auth: AuthMiddlewares, limits: RateLimiters): Router {
  const router = Router();

  // La sesión (normal o anónima de Supabase) es opcional: sirve para atribuir la foto
  // y limitar subidas por persona en lugar de solo por IP.
  router.post("/upload-photo", limits.upload, auth.optionalAuth, singlePhoto, async (req: AuthRequest, res) => {
    if (!req.file) throw new ValidationError("Debe adjuntar una foto en formato JPG o PNG.");
    res.json(
      await uc.uploadReportPhoto.execute({
        content: req.file.buffer,
        mimeType: req.file.mimetype,
        originalName: req.file.originalname,
        uploaderKey: requesterKey(req),
        uploaderId: req.user?.sub ?? null,
      }),
    );
  });

  router.post("/check-duplicates", limits.duplicateCheck, async (req, res) => {
    res.json(await uc.checkDuplicates.execute(req.body ?? {}));
  });

  // 201 si se creó; 200 si era un envío repetido (devuelve el mismo reporte).
  router.post("/", limits.report, auth.optionalAuth, async (req: AuthRequest, res) => {
    const result = await uc.createReport.execute({
      ...(req.body ?? {}),
      userId: req.user?.sub ?? null,
      uploaderKey: requesterKey(req),
    });
    res.status(result.alreadySubmitted ? 200 : 201).json(result);
  });

  router.get("/track/:code", limits.track, async (req, res) => {
    res.set("Cache-Control", "no-store");
    res.json(await uc.trackReport.execute(req.params.code));
  });

  return router;
}

/** RF04: sector aproximado de unas coordenadas. */
export function locationRoutes(uc: UseCases, limits: RateLimiters): Router {
  const router = Router();
  // Cada consulta nueva llega a Nominatim (OSM): se limita para respetar su política de uso.
  router.get("/reverse-geocode", limits.geocode, async (req, res) => {
    res.json(await uc.resolveSector.execute({ lat: req.query.lat, lng: req.query.lng }));
  });
  return router;
}

/** «Mis casos» del usuario (cuenta registrada o sesión anónima). */
export function userRoutes(uc: UseCases, auth: AuthMiddlewares, limits: RateLimiters): Router {
  const router = Router();
  router.get("/reports", auth.authenticateJWT, async (req: AuthRequest, res) => {
    res.set("Cache-Control", "no-store");
    res.json(await uc.listMyReports.execute(req.user!.sub));
  });

  // Tras iniciar sesión, la app envía el token de su sesión anónima anterior.
  router.post(
    "/claim-anonymous-reports",
    limits.auth,
    auth.authenticateJWT,
    auth.requireRegistered,
    async (req: AuthRequest, res) => {
      res.json(
        await uc.claimAnonymousReports.execute({
          userId: req.user!.sub,
          anonymousToken: req.body?.anonymousToken,
        }),
      );
    },
  );
  return router;
}
