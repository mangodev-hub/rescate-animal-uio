/// RF06 (HU06): caso activo cercano que podría ser el mismo animal.
class DuplicateCandidate {
  const DuplicateCandidate({
    required this.id,
    required this.trackingCode,
    required this.photoUrl,
    required this.createdAt,
    required this.distanceMeters,
    required this.status,
    required this.linkedReportsCount,
    this.description,
    this.sector,
    this.severity,
    this.textSimilarity,
  });

  final String id;
  final String trackingCode;
  final String? description;
  final String photoUrl;
  final String? sector;
  final String? severity;
  final String status;
  final DateTime createdAt;
  final int distanceMeters;

  /// Similitud del coseno entre descripciones (0–1), si es comparable.
  final double? textSimilarity;
  final int linkedReportsCount;
}
