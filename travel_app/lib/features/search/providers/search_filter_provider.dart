import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:equatable/equatable.dart';
import 'package:travel_app/features/discovery/providers/discovery_providers.dart';
import 'package:travel_app/shared/models/destination_model.dart';

part 'search_filter_provider.g.dart';

class FilterCriteria extends Equatable {
  final String searchQuery;
  final List<String> selectedCategories;
  final List<String> selectedBudgets;
  final List<String> selectedSeasons;
  final List<String> selectedSuitableFor;
  final int maxDuration;

  const FilterCriteria({
    this.searchQuery = '',
    this.selectedCategories = const [],
    this.selectedBudgets = const [],
    this.selectedSeasons = const [],
    this.selectedSuitableFor = const [],
    this.maxDuration = 14, // Mặc định 14 ngày (không filter gì khi khởi động)
  });

  FilterCriteria copyWith({
    String? searchQuery,
    List<String>? selectedCategories,
    List<String>? selectedBudgets,
    List<String>? selectedSeasons,
    List<String>? selectedSuitableFor,
    int? maxDuration,
  }) {
    return FilterCriteria(
      searchQuery: searchQuery ?? this.searchQuery,
      selectedCategories: selectedCategories ?? this.selectedCategories,
      selectedBudgets: selectedBudgets ?? this.selectedBudgets,
      selectedSeasons: selectedSeasons ?? this.selectedSeasons,
      selectedSuitableFor: selectedSuitableFor ?? this.selectedSuitableFor,
      maxDuration: maxDuration ?? this.maxDuration,
    );
  }

  bool get isAnyFilterActive =>
      selectedCategories.isNotEmpty ||
      selectedBudgets.isNotEmpty ||
      selectedSeasons.isNotEmpty ||
      selectedSuitableFor.isNotEmpty ||
      maxDuration < 14;

  bool get isQuerying => searchQuery.isNotEmpty;

  bool get hasActiveSearch => isAnyFilterActive || isQuerying;

  @override
  List<Object?> get props => [
    searchQuery,
    selectedCategories,
    selectedBudgets,
    selectedSeasons,
    selectedSuitableFor,
    maxDuration,
  ];
}

String _normalizeSearchText(String value) {
  const diacritics = {
    'à': 'a',
    'á': 'a',
    'ạ': 'a',
    'ả': 'a',
    'ã': 'a',
    'â': 'a',
    'ầ': 'a',
    'ấ': 'a',
    'ậ': 'a',
    'ẩ': 'a',
    'ẫ': 'a',
    'ă': 'a',
    'ằ': 'a',
    'ắ': 'a',
    'ặ': 'a',
    'ẳ': 'a',
    'ẵ': 'a',
    'è': 'e',
    'é': 'e',
    'ẹ': 'e',
    'ẻ': 'e',
    'ẽ': 'e',
    'ê': 'e',
    'ề': 'e',
    'ế': 'e',
    'ệ': 'e',
    'ể': 'e',
    'ễ': 'e',
    'ì': 'i',
    'í': 'i',
    'ị': 'i',
    'ỉ': 'i',
    'ĩ': 'i',
    'ò': 'o',
    'ó': 'o',
    'ọ': 'o',
    'ỏ': 'o',
    'õ': 'o',
    'ô': 'o',
    'ồ': 'o',
    'ố': 'o',
    'ộ': 'o',
    'ổ': 'o',
    'ỗ': 'o',
    'ơ': 'o',
    'ờ': 'o',
    'ớ': 'o',
    'ợ': 'o',
    'ở': 'o',
    'ỡ': 'o',
    'ù': 'u',
    'ú': 'u',
    'ụ': 'u',
    'ủ': 'u',
    'ũ': 'u',
    'ư': 'u',
    'ừ': 'u',
    'ứ': 'u',
    'ự': 'u',
    'ử': 'u',
    'ữ': 'u',
    'ỳ': 'y',
    'ý': 'y',
    'ỵ': 'y',
    'ỷ': 'y',
    'ỹ': 'y',
    'đ': 'd',
  };
  final normalized = value.trim().toLowerCase();
  return String.fromCharCodes(
    normalized.runes.map((rune) {
      final replacement = diacritics[String.fromCharCode(rune)];
      return replacement?.codeUnitAt(0) ?? rune;
    }),
  ).replaceAll(RegExp(r'\s+'), ' ');
}

String _categoryKey(String value) {
  switch (_normalizeSearchText(value)) {
    case 'beach':
    case 'beaches':
    case 'bai bien':
    case 'sea':
      return 'bien';
    case 'mountain':
    case 'mountains':
      return 'nui';
    case 'city':
    case 'urban':
      return 'thanh pho';
    case 'culture':
    case 'historical':
      return 'van hoa';
    case 'resort':
    case 'relaxation':
      return 'nghi duong';
    case 'adventure':
      return 'mao hiem';
    case 'nature':
      return 'thien nhien';
    default:
      return _normalizeSearchText(value);
  }
}

String _budgetKey(String value) {
  final normalized = _normalizeSearchText(value);
  if (['\$', 'cheap', 'low', 'gia re', 'budget'].contains(normalized)) {
    return 'cheap';
  }
  if ([
    '\$\$',
    'medium',
    'moderate',
    'trung binh',
    'standard',
  ].contains(normalized)) {
    return 'medium';
  }
  if (['\$\$\$', 'luxury', 'high', 'cao cap'].contains(normalized)) {
    return 'luxury';
  }
  return normalized;
}

String? _budgetBand(DestinationModel destination) {
  final estimatedBudget = destination.estimatedDailyBudget;
  if (estimatedBudget != null) {
    if (estimatedBudget < 500000) return 'budget_under_500k';
    if (estimatedBudget <= 1500000) return 'budget_500k_to_1_5m';
    return 'budget_over_1_5m';
  }

  switch (_budgetKey(destination.budgetLevel ?? '')) {
    case 'cheap':
      return 'budget_under_500k';
    case 'medium':
      return 'budget_500k_to_1_5m';
    case 'luxury':
      return 'budget_over_1_5m';
    default:
      return null;
  }
}

String _suitableForKey(String value) {
  switch (_normalizeSearchText(value)) {
    case 'family':
    case 'families':
    case 'gia dinh':
      return 'family';
    case 'couple':
    case 'couples':
    case 'cap doi':
      return 'couple';
    case 'friends':
    case 'friend group':
    case 'nhom ban':
      return 'friends';
    case 'solo':
    case 'alone':
    case 'ca nhan':
      return 'solo';
    default:
      return _normalizeSearchText(value);
  }
}

String _seasonKey(String value) {
  final normalized = _normalizeSearchText(value);
  switch (normalized) {
    case 'xuan':
    case 'spring':
      return 'spring';
    case 'ha':
    case 'summer':
      return 'summer';
    case 'thu':
    case 'autumn':
    case 'fall':
      return 'autumn';
    case 'dong':
    case 'winter':
      return 'winter';
    case 'quanh nam':
    case 'all year':
    case 'year round':
    case 'all seasons':
      return 'all';
    default:
      return normalized;
  }
}

bool destinationMatchesFilters(
  DestinationModel destination,
  FilterCriteria filters,
) {
  final query = _normalizeSearchText(filters.searchQuery);
  if (query.isNotEmpty) {
    final searchableText = [
      destination.name,
      destination.nameLowerCase,
      destination.province ?? '',
      destination.country,
      destination.address ?? '',
      destination.description,
      destination.category ?? '',
      ...destination.tags,
      ...destination.searchKeywords,
      ...destination.topActivities,
    ].map(_normalizeSearchText);

    if (!searchableText.any((value) => value.contains(query))) return false;
  }

  if (filters.selectedCategories.isNotEmpty) {
    final categories = [
      if (destination.category != null) destination.category!,
      ...destination.tags,
    ].map(_categoryKey).toSet();
    if (!filters.selectedCategories
        .map(_categoryKey)
        .any(categories.contains)) {
      return false;
    }
  }

  if (filters.selectedBudgets.isNotEmpty) {
    final budgetBand = _budgetBand(destination);
    if (budgetBand == null || !filters.selectedBudgets.contains(budgetBand)) {
      return false;
    }
  }

  if (filters.selectedSeasons.isNotEmpty) {
    final seasons = destination.bestTimeToVisit.map(_seasonKey).toSet();
    final isAvailableYearRound = seasons.contains('all');
    final hasMatchingSeason = filters.selectedSeasons
        .map(_seasonKey)
        .any(
          (season) => season == 'all'
              ? isAvailableYearRound
              : isAvailableYearRound || seasons.contains(season),
        );
    if (!hasMatchingSeason) return false;
  }

  if (filters.selectedSuitableFor.isNotEmpty) {
    final suitableFor = destination.suitableFor.map(_suitableForKey).toSet();
    if (!filters.selectedSuitableFor
        .map(_suitableForKey)
        .any(suitableFor.contains)) {
      return false;
    }
  }

  if (filters.maxDuration < 14) {
    final duration = destination.idealDuration;
    if (duration == null || duration > filters.maxDuration) return false;
  }

  return true;
}

@riverpod
class SearchFilter extends _$SearchFilter {
  @override
  FilterCriteria build() {
    return const FilterCriteria();
  }

  void updateQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void toggleCategory(String category) {
    final categories = List<String>.from(state.selectedCategories);
    if (categories.contains(category)) {
      categories.remove(category);
    } else {
      categories.add(category);
    }
    state = state.copyWith(selectedCategories: categories);
  }

  void toggleBudget(String budget) {
    final budgets = List<String>.from(state.selectedBudgets);
    if (budgets.contains(budget)) {
      budgets.remove(budget);
    } else {
      budgets.add(budget);
    }
    state = state.copyWith(selectedBudgets: budgets);
  }

  void toggleSeason(String season) {
    final seasons = List<String>.from(state.selectedSeasons);
    if (seasons.contains(season)) {
      seasons.remove(season);
    } else {
      seasons.add(season);
    }
    state = state.copyWith(selectedSeasons: seasons);
  }

  void toggleSuitableFor(String suitable) {
    final suitableList = List<String>.from(state.selectedSuitableFor);
    if (suitableList.contains(suitable)) {
      suitableList.remove(suitable);
    } else {
      suitableList.add(suitable);
    }
    state = state.copyWith(selectedSuitableFor: suitableList);
  }

  void setMaxDuration(int duration) {
    state = state.copyWith(maxDuration: duration);
  }

  void clearQuery() {
    state = state.copyWith(searchQuery: '');
  }

  void clearFilters() {
    state = FilterCriteria(
      searchQuery: state.searchQuery,
      maxDuration: 14, // Reset về default
    );
  }

  void resetAll() {
    state = const FilterCriteria();
  }
}

@riverpod
Future<List<DestinationModel>> destinationSearchResults(Ref ref) async {
  final catalog = await ref.watch(catalogDestinationsProvider.future);
  final filters = ref.watch(searchFilterProvider);

  if (catalog.isEmpty) return [];

  return catalog
      .where((destination) => destinationMatchesFilters(destination, filters))
      .toList();
}
