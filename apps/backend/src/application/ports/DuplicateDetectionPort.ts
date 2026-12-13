// RF06 (HU06): puerto de detección de posibles reportes duplicados.
import type { DuplicateCandidate, DuplicateQuery, DuplicateRules } from "../../domain/duplicates";

export type { DuplicateCandidate, DuplicateQuery, DuplicateRules } from "../../domain/duplicates";

export interface DuplicateDetectionPort {
  findCandidates(
    query: DuplicateQuery,
    rules?: Partial<DuplicateRules>,
  ): Promise<DuplicateCandidate[]>;
}
