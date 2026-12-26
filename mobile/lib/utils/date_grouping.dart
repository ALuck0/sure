/// A run of items that share a calendar day.
class DateGroup<T> {
  /// The day, at local midnight. Null when the items' date can't be parsed.
  final DateTime? day;
  final List<T> items;

  const DateGroup(this.day, this.items);
}

/// Groups [items] by calendar day, most recent day first. Items keep their
/// relative order within a day. Items with an unparseable date go last.
List<DateGroup<T>> groupByDay<T>(
  Iterable<T> items, {
  required String Function(T item) dateOf,
}) {
  final byDay = <DateTime, List<T>>{};
  final undated = <T>[];

  for (final item in items) {
    final date = DateTime.tryParse(dateOf(item));
    if (date == null) {
      undated.add(item);
    } else {
      final day = DateTime(date.year, date.month, date.day);
      byDay.putIfAbsent(day, () => []).add(item);
    }
  }

  final days = byDay.keys.toList()..sort((a, b) => b.compareTo(a));
  return [
    for (final day in days) DateGroup(day, byDay[day]!),
    if (undated.isNotEmpty) DateGroup(null, undated),
  ];
}
