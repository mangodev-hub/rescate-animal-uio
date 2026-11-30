// Prueba de integración del adaptador PostGIS (RF06) contra la base de datos real.
// Todo ocurre dentro de una transacción que se revierte al final: no deja datos.
// Se omite si la base no está disponible (DATABASE_URL de Supabase sin configurar).
import "dotenv/config";
import assert from "node:assert/strict";
import { after, test } from "node:test";
import { PrismaClient, type Prisma } from "@prisma/client";
import { PrismaDuplicateDetectionAdapter } from "./PrismaDuplicateDetectionAdapter";

const prisma = new PrismaClient();
const dbAvailable = await Promise.race([
  prisma.$queryRaw`SELECT 1`.then(() => true).catch(() => false),
  new Promise<boolean>((resolve) => setTimeout(() => resolve(false), 3000)),
]);
after(() => prisma.$disconnect().catch(() => undefined));

class Rollback extends Error {}

/** Ejecuta `body` en una transacción y la revierte siempre. */
async function inRolledBackTransaction(body: (tx: Prisma.TransactionClient) => Promise<void>) {
  try {
    await prisma.$transaction(async (tx) => {
      await body(tx);
      throw new Rollback();
    });
  } catch (error) {
    if (!(error instanceof Rollback)) throw error;
  }
}

const ORIGIN = { latitude: -0.18, longitude: -78.48 };
const METERS_PER_DEGREE = 111_320;

test(
  "RF06 · PostGIS preselecciona por radio (ST_DWithin) y ventana; Haversine da la distancia",
  { skip: dbAvailable ? false : "PostgreSQL/PostGIS no disponible" },
  async () => {
    await inRolledBackTransaction(async (tx) => {
      let n = 0;
      const create = (data: Partial<Prisma.ReportUncheckedCreateInput> & { latitude: number }) =>
        tx.report.create({
          data: {
            trackingCode: `PGTEST${String(++n).padStart(4, "0")}`,
            photoUrl: `https://storage.test/reportes/pgtest-${n}.jpg`,
            description: "perro café herido en la parada",
            severity: "URGENTE",
            longitude: ORIGIN.longitude,
            ...data,
          },
        });

      const near = await create({ latitude: ORIGIN.latitude + 120 / METERS_PER_DEGREE });
      await create({ latitude: ORIGIN.latitude + 1000 / METERS_PER_DEGREE }); // fuera del radio
      await create({ latitude: ORIGIN.latitude, verificationStatus: "DESCARTADO" });
      await create({ latitude: ORIGIN.latitude, status: "CERRADO" });
      await create({ latitude: ORIGIN.latitude, createdAt: new Date(Date.now() - 72 * 3_600_000) });
      await create({ latitude: ORIGIN.latitude, parentReportId: near.id });

      // La columna calculada existe y PostGIS la llenó a partir de latitude/longitude.
      const [{ wkt }] = await tx.$queryRaw<{ wkt: string }[]>`
        SELECT ST_AsText(location::geometry) AS wkt FROM reports WHERE id = ${near.id}`;
      assert.match(wkt, /^POINT\(-78\.48 -0\.17/);

      const adapter = new PrismaDuplicateDetectionAdapter(tx, {
        radiusMeters: 300,
        windowHours: 48,
        minTextSimilarity: 0.1,
        maxResults: 3,
      });
      const candidates = await adapter.findCandidates({
        ...ORIGIN,
        description: "perro café herido",
      });

      assert.deepEqual(
        candidates.map((c) => c.id),
        [near.id],
        "solo el reporte activo, reciente, principal y dentro de 300 m",
      );
      assert.ok(Math.abs(candidates[0].distanceMeters - 120) <= 1, `distancia ${candidates[0].distanceMeters}`);
      assert.ok(candidates[0].textSimilarity! > 0.6);
    });
  },
);
