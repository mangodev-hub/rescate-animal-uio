// Prueba de integración del adaptador PostGIS (RF06) contra la base de datos real.
// Todo ocurre dentro de una transacción que se revierte al final: no deja datos.
// Se omite si la base no está disponible (DATABASE_URL de Supabase sin configurar).
import "dotenv/config";
import assert from "node:assert/strict";
import net from "node:net";
import { after, test } from "node:test";
import { PrismaClient, type Prisma } from "@prisma/client";
import { PrismaDuplicateDetectionAdapter } from "./PrismaDuplicateDetectionAdapter";

function isTcpReachable(databaseUrl: string | undefined, timeoutMs = 2000): Promise<boolean> {
  if (!databaseUrl) return Promise.resolve(false);
  let host: string;
  let port: number;
  try {
    const parsed = new URL(databaseUrl);
    host = parsed.hostname;
    port = Number(parsed.port) || 5432;
    if (!host) return Promise.resolve(false);
  } catch {
    return Promise.resolve(false);
  }

  return new Promise((resolve) => {
    const socket = net.createConnection({ host, port });
    const done = (ok: boolean) => {
      socket.removeAllListeners();
      socket.destroy();
      resolve(ok);
    };
    socket.setTimeout(timeoutMs);
    socket.once("connect", () => done(true));
    socket.once("timeout", () => done(false));
    socket.once("error", () => done(false));
  });
}

async function connectPrismaIfAvailable(): Promise<PrismaClient | null> {
  if (!(await isTcpReachable(process.env.DATABASE_URL))) return null;
  const client = new PrismaClient();
  let timer: ReturnType<typeof setTimeout> | undefined;
  try {
    const ok = await Promise.race([
      client.$queryRaw`SELECT 1`.then(() => true).catch(() => false),
      new Promise<boolean>((resolve) => {
        timer = setTimeout(() => resolve(false), 3000);
        timer.unref();
      }),
    ]);
    if (ok) return client;
  } finally {
    if (timer) clearTimeout(timer);
  }
  await client.$disconnect().catch(() => undefined);
  return null;
}

const prisma = await connectPrismaIfAvailable();
const dbAvailable = prisma !== null;
after(() => prisma?.$disconnect().catch(() => undefined));

class Rollback extends Error {}

/** Ejecuta `body` en una transacción y la revierte siempre. */
async function inRolledBackTransaction(body: (tx: Prisma.TransactionClient) => Promise<void>) {
  try {
    await prisma!.$transaction(async (tx) => {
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
      assert.equal("trackingCode" in candidates[0], false, "no expone trackingCode");
    });
  },
);
