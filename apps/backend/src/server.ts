import { buildContainer } from "./infrastructure/container";
import { config } from "./infrastructure/config";
import { createApp } from "./infrastructure/http/app";
import { SmartVisionAdapter } from "./infrastructure/adapters/SmartVisionAdapter";

// Punto de entrada: arma las dependencias y levanta el adaptador HTTP.
const { prisma, useCases, verifier, users, uploadsDir, cleanupOrphanPhotos } = buildContainer();

const app = createApp({
  useCases,
  verifier,
  users,
  uploadsDir,
  isAllowedOrigin: config.isAllowedOrigin,
  trustProxy: config.trustProxy,
  hsts: config.isProduction,
});

/** Borra las fotos que nunca llegaron a un reporte (cambios de foto, flujos abandonados). */
async function cleanupPhotos() {
  try {
    const { removed } = await cleanupOrphanPhotos.execute();
    if (removed > 0) console.log(` Limpieza: ${removed} foto(s) huérfana(s) eliminada(s).`);
  } catch (error) {
    console.error("No se pudo limpiar las fotos huérfanas:", error);
  }
}

const server = app.listen(config.port, async () => {
  console.log(` Servidor Backend Rescate Animal Quito corriendo en http://localhost:${config.port}`);
  console.log(` Supabase: ${config.supabase.url}`);

  if (!config.supabase.secretKey) {
    console.warn(" SUPABASE_SECRET_KEY no definido: las fotos se guardan en ./uploads (solo desarrollo).");
  }

  try {
    await prisma.$queryRaw`select 1`;
    console.log(" Conexión con la base de datos de Supabase: OK");
  } catch (error) {
    console.error(" No se pudo conectar a la base de datos. Revisa DATABASE_URL en .env.", error);
  }

  SmartVisionAdapter.warmUp();
  void cleanupPhotos();
});

const cleanupTimer = setInterval(cleanupPhotos, config.uploads.cleanupIntervalMinutes * 60_000);
cleanupTimer.unref();

const shutdown = () => {
  clearInterval(cleanupTimer);
  server.close(() => void prisma.$disconnect().finally(() => process.exit(0)));
};
process.on("SIGINT", shutdown);
process.on("SIGTERM", shutdown);
