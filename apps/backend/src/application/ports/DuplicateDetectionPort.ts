// RF06 (HU06): puerto de detección de posibles reportes duplicados.
import type { DuplicateCandidate, DuplicateQuery } from "../../domain/duplicates";

export type { DuplicateCandidate, DuplicateQuery } from "../../domain/duplicates";

export interface DuplicateDetectionPort {
  findCandidates(query: DuplicateQuery): Promise<DuplicateCandidate[]>;
}
