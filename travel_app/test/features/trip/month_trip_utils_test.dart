import 'package:flutter_test/flutter_test.dart';
import 'package:travel_app/features/trip/utils/month_trip_utils.dart';

void main() {
  group('isDateInMonth', () {
    test('includes the first moment of a month', () {
      expect(isDateInMonth(DateTime(2026, 11, 1), DateTime(2026, 11)), isTrue);
    });

    test('excludes the first moment of the following month', () {
      expect(isDateInMonth(DateTime(2026, 12, 1), DateTime(2026, 11)), isFalse);
    });

    test('handles the December to January year boundary', () {
      expect(
        isDateInMonth(DateTime(2025, 12, 31, 23, 59), DateTime(2025, 12)),
        isTrue,
      );
      expect(isDateInMonth(DateTime(2026, 1, 1), DateTime(2025, 12)), isFalse);
      expect(isDateInMonth(DateTime(2026, 1, 31), DateTime(2026, 1)), isTrue);
    });
  });
}
