import 'scheduler.dart';

/// Per-item state derived from the append-only review log.
class ItemProgress {
  const ItemProgress({
    required this.itemId,
    required this.introduced,
    required this.dueAt,
    required this.intervalDays,
    required this.successfulReviews,
    required this.latestRating,
  });

  final String itemId;
  final bool introduced;
  final DateTime? dueAt;
  final double? intervalDays;
  final int successfulReviews;
  final Rating? latestRating;
}

class MasterySummary {
  const MasterySummary({
    required this.introduced,
    required this.due,
    required this.mastered,
  });
  final int introduced;
  final int due;
  final int mastered;
}

/// Mastered = distinct item with >= 3 successful reviews (Good/Easy),
/// latest rating Good/Easy, and scheduled interval >= 14 days. This is a report
/// definition from the PRD; it is not a measure of fluency.
bool isMastered(ItemProgress p) =>
    p.introduced &&
    p.successfulReviews >= 3 &&
    (p.latestRating?.isSuccess ?? false) &&
    (p.intervalDays ?? 0) >= 14;

/// Due = introduced item whose due time is at or before [now].
bool isDue(ItemProgress p, DateTime now) =>
    p.introduced && p.dueAt != null && !p.dueAt!.isAfter(now);

MasterySummary summarise(Iterable<ItemProgress> items, DateTime now) {
  var introduced = 0;
  var due = 0;
  var mastered = 0;
  for (final p in items) {
    if (p.introduced) introduced++;
    if (isDue(p, now)) due++;
    if (isMastered(p)) mastered++;
  }
  return MasterySummary(introduced: introduced, due: due, mastered: mastered);
}
