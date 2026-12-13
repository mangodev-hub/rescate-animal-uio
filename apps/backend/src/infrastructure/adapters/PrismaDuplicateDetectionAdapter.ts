import { Prisma, type PrismaClient } from "@prisma/client";
import type {
  DuplicateCandidate,
  DuplicateDetectionPort,
  DuplicateQuery,
} from "../../application/ports/DuplicateDetectionPort";
import { rankDuplicateCandidates, type DuplicateRules, type NearbyReport } from "../../domain/duplicates";
import { ACTIVE_STATUSES } from "../../domain/reportLifecycle";

export type DuplicateDetectionOptions = DuplicateRules;

/** Cliente con consultas SQL crudas: el `PrismaClient` o una transacción (pruebas). */
type RawQueryClient = Pick<PrismaClient, "$queryRaw">;

/** Máximo de reportes cercanos que se traen de la base antes de puntuarlos. */
const PRESELECTION_LIMIT = 50;

/**
 * Implementa RF06 sobre PostgreSQL/PostGIS:
 *  1. Preselección en la base con `ST_DWithin` sobre la columna `geography` indexada (GIST),
 *     más la ventana de tiempo y los estados activos.
 *  2. En el dominio (`rankDuplicateCandidates`): distancia exacta de Haversine,
 *     similitud del coseno de las descripciones y puntaje para ordenar.
 */
export class PrismaDuplicateDetectionAdapter implements DuplicateDetectionPort {
  constructor(
    private readonly db: RawQueryClient,
    private readonly options: DuplicateDetectionOptions,
  ) {}

  async findCandidates(
    query: DuplicateQuery,
    rulesOverride?: Partial<DuplicateRules>,
  ): Promise<DuplicateCandidate[]> {
    const effectiveRules: DuplicateRules = { ...this.options, ...rulesOverride };
    const { radiusMeters, windowHours } = effectiveRules;
    const point = Prisma.sql`ST_SetSRID(ST_MakePoint(${query.longitude}::float8, ${query.latitude}::float8), 4326)::geography`;

    // `created_at` se guarda en UTC sin zona horaria (convención de Prisma).
    const nearby = await this.db.$queryRaw<NearbyReport[]>`
      SELECT id,
             description,
             photo_url            AS "photoUrl",
             sector,
             severity::text       AS severity,
             status,
             created_at           AS "createdAt",
             latitude,
             longitude,
             linked_reports_count AS "linkedReportsCount"
        FROM reports
       WHERE location IS NOT NULL
         AND parent_report_id IS NULL
         AND status IN (${Prisma.join(ACTIVE_STATUSES)})
         AND verification_status <> 'DESCARTADO'
         AND created_at >= (now() AT TIME ZONE 'UTC') - ${windowHours}::float8 * interval '1 hour'
         AND ST_DWithin(location, ${point}, ${radiusMeters}::float8)
       ORDER BY created_at DESC
       LIMIT ${PRESELECTION_LIMIT}`;

    return rankDuplicateCandidates(query, nearby, effectiveRules);
  }
}
