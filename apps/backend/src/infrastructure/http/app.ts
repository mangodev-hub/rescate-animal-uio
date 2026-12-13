import cors from "cors";
import express, { type Express } from "express";
import type { AccessTokenVerifierPort } from "../../application/ports/SecurityPorts";
import type { UserRepositoryPort } from "../../application/ports/UserRepositoryPort";
import { errorHandler } from "./errorHandler";
import { createAuthMiddlewares } from "./middlewares/auth.middleware";
import { createRateLimiters } from "./rateLimiters";
import { securityHeaders } from "./securityHeaders";
import { authRoutes } from "./routes/auth.routes";
import { locationRoutes, reportRoutes, userRoutes } from "./routes/reports.routes";
import { adminRoutes, rescuerRoutes } from "./routes/rescuer.routes";
import type { UseCases } from "./useCases";

export interface AppOptions {
  useCases: UseCases;
  /** Verifica los JWT de Supabase Auth. */
  verifier: AccessTokenVerifierPort;
  /** Para leer el rol y estado actuales de la cuenta en las rutas protegidas. */
  users: UserRepositoryPort;
  isAllowedOrigin: (origin: string) => boolean;
  /** Carpeta servida en `/uploads` (solo con almacenamiento local de desarrollo). */
  uploadsDir?: string;
  /** Las pruebas de integración lo desactivan para no chocar con los límites por IP. */
  rateLimit?: boolean;
  /** Valor de `trust proxy` de Express (IP real detrás de un proxy). */
  trustProxy?: boolean | number | string;
  /** Envía HSTS (solo en producción, detrás de HTTPS). */
  hsts?: boolean;
}

/** Adaptador HTTP (Express): traduce peticiones a casos de uso. No contiene reglas de negocio. */
export function createApp(options: AppOptions): Express {
  const app = express();
  const auth = createAuthMiddlewares(options.verifier, options.users);
  const limits = createRateLimiters(options.rateLimit ?? true);
  const uc = options.useCases;

  app.disable("x-powered-by");
  if (options.trustProxy) app.set("trust proxy", options.trustProxy);
  app.use(securityHeaders({ hsts: options.hsts ?? false }));
  app.use(
    cors({
      origin: (origin, callback) =>
        callback(null, !origin || options.isAllowedOrigin(origin)),
    }),
  );
  // Tope general por IP para toda la API (además de los límites por ruta).
  app.use("/api", limits.api);
  app.use(express.json({ limit: "100kb" }));
  if (options.uploadsDir) {
    app.use(
      "/uploads",
      express.static(options.uploadsDir, { dotfiles: "deny", index: false, redirect: false }),
    );
  }

  app.get("/api/v1/health", (_req, res) => {
    res.json({ ok: true });
  });
  app.use("/api/v1/auth", authRoutes(uc, auth, limits));
  app.use("/api/v1/reports", reportRoutes(uc, auth, limits));
  app.use("/api/v1/location", locationRoutes(uc, limits));
  app.use("/api/v1/user", userRoutes(uc, auth, limits));
  app.use("/api/v1/rescuer", rescuerRoutes(uc, auth));
  app.use("/api/v1/admin", adminRoutes(uc, auth));

  app.use("/api", (_req, res) => {
    res.status(404).json({ error: "Ruta no encontrada." });
  });
  app.use(errorHandler);
  return app;
}
