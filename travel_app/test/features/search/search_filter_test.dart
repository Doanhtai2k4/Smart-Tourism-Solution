import 'package:flutter_test/flutter_test.dart';
import 'package:travel_app/features/search/providers/search_filter_provider.dart';
import 'package:travel_app/shared/models/destination_model.dart';

void main() {
  final destination = _destination();

  group('destinationMatchesFilters', () {
    test('reads estimated daily budget from Firestore data', () {
      final parsed = DestinationModel.fromFirestore('test', {
        'estimatedDailyBudget': 800000,
      });

      expect(parsed.estimatedDailyBudget, 800000);
    });

    test('search ignores Vietnamese accents', () {
      expect(
        destinationMatchesFilters(
          destination,
          const FilterCriteria(searchQuery: 'da lat'),
        ),
        isTrue,
      );
    });

    test('matches categories from tags and aliases from stored data', () {
      expect(
        destinationMatchesFilters(
          destination,
          const FilterCriteria(selectedCategories: ['Thành phố']),
        ),
        isTrue,
      );
    });

    test('matches legacy budget levels and localized suitability values', () {
      expect(
        destinationMatchesFilters(
          destination,
          const FilterCriteria(
            selectedBudgets: ['budget_500k_to_1_5m'],
            selectedSuitableFor: ['Gia đình', 'Cặp đôi'],
          ),
        ),
        isTrue,
      );
    });

    test('classifies estimated daily budgets at range boundaries', () {
      expect(
        destinationMatchesFilters(
          _destination(estimatedDailyBudget: 499999),
          const FilterCriteria(selectedBudgets: ['budget_under_500k']),
        ),
        isTrue,
      );
      expect(
        destinationMatchesFilters(
          _destination(estimatedDailyBudget: 500000),
          const FilterCriteria(selectedBudgets: ['budget_500k_to_1_5m']),
        ),
        isTrue,
      );
      expect(
        destinationMatchesFilters(
          _destination(estimatedDailyBudget: 1500001),
          const FilterCriteria(selectedBudgets: ['budget_over_1_5m']),
        ),
        isTrue,
      );
    });

    test('prefers entered estimate over the legacy budget level', () {
      expect(
        destinationMatchesFilters(
          _destination(estimatedDailyBudget: 1600000, budgetLevel: r'$'),
          const FilterCriteria(selectedBudgets: ['budget_over_1_5m']),
        ),
        isTrue,
      );
    });

    test('year-round destinations match a selected season', () {
      expect(
        destinationMatchesFilters(
          destination,
          const FilterCriteria(selectedSeasons: ['Hạ']),
        ),
        isTrue,
      );
    });

    test('duration filtering excludes destinations without duration data', () {
      expect(
        destinationMatchesFilters(
          _destination(idealDuration: null),
          const FilterCriteria(maxDuration: 2),
        ),
        isFalse,
      );
    });
  });
}

DestinationModel _destination({
  int? idealDuration = 3,
  int? estimatedDailyBudget,
  String? budgetLevel = r'$$',
}) => DestinationModel(
  id: 'da-lat',
  name: 'Đà Lạt',
  description: 'Thành phố nghỉ dưỡng',
  images: const [],
  tags: const ['thành phố'],
  category: 'Văn hóa',
  country: 'Việt Nam',
  nameLowerCase: 'đà lạt',
  createdAt: DateTime(2024),
  updatedAt: DateTime(2024),
  suitableFor: const ['Family', 'Couples'],
  bestTimeToVisit: const ['Quanh nam'],
  budgetLevel: budgetLevel,
  estimatedDailyBudget: estimatedDailyBudget,
  idealDuration: idealDuration,
);
