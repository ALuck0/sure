import 'package:flutter_test/flutter_test.dart';
import 'package:sure_mobile/utils/date_grouping.dart';

void main() {
  List<DateGroup<(String, String)>> group(List<(String, String)> items) =>
      groupByDay(items, dateOf: (item) => item.$2);

  test('orders days most recent first and keeps item order within a day', () {
    final groups = group([
      ('a', '2026-12-22'),
      ('b', '2026-12-24'),
      ('c', '2026-12-22'),
      ('d', '2025-12-24'),
    ]);

    expect(groups.map((g) => g.day), [
      DateTime(2026, 12, 24),
      DateTime(2026, 12, 22),
      DateTime(2025, 12, 24),
    ]);
    expect(groups[1].items.map((i) => i.$1), ['a', 'c']);
  });

  test('ignores the time of day', () {
    final groups = group([
      ('a', '2026-12-22T23:30:00'),
      ('b', '2026-12-22'),
    ]);

    expect(groups, hasLength(1));
    expect(groups.single.day, DateTime(2026, 12, 22));
  });

  test('puts unparseable dates last', () {
    final groups = group([('a', 'soon'), ('b', '2026-12-22'), ('c', '')]);

    expect(groups.last.day, isNull);
    expect(groups.last.items.map((i) => i.$1), ['a', 'c']);
  });

  test('returns nothing for no items', () {
    expect(group([]), isEmpty);
  });
}
