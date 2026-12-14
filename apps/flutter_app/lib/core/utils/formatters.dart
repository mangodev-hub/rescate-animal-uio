import 'package:intl/intl.dart';

/// «hace 5 min», «hace 3 h», «hace 2 días».
String timeAgo(DateTime date, {DateTime? now}) {
  final diff = (now ?? DateTime.now()).difference(date.toLocal());
  if (diff.inSeconds < 60) return 'hace un momento';
  if (diff.inMinutes < 60) return 'hace ${diff.inMinutes} min';
  if (diff.inHours < 24) return 'hace ${diff.inHours} h';
  if (diff.inDays == 1) return 'hace 1 día';
  if (diff.inDays < 30) return 'hace ${diff.inDays} días';
  return 'el ${DateFormat('d MMM y', 'es').format(date.toLocal())}';
}

String formatDateTime(DateTime date) =>
    DateFormat("d MMM y, HH:mm", 'es').format(date.toLocal());

/// «1 caso», «3 casos»: concuerda el sustantivo con la cantidad.
String countLabel(int count, String singular, String plural) =>
    '$count ${count == 1 ? singular : plural}';

String formatDistance(num meters) => meters < 1000
    ? 'a ${meters.round()} m'
    : 'a ${(meters / 1000).toStringAsFixed(1)} km';

String formatCoords(double lat, double lng) =>
    '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}';

String googleMapsUrl(double lat, double lng) =>
    'https://www.google.com/maps?q=$lat,$lng';
