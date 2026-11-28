import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:travel_app/core/extensions/context_l10n.dart';
import 'package:travel_app/features/search/providers/search_filter_provider.dart';

class ActiveFiltersHeader extends ConsumerWidget {
  const ActiveFiltersHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(searchFilterProvider);
    final notifier = ref.read(searchFilterProvider.notifier);

    if (!filter.isAnyFilterActive) return const SizedBox.shrink();

    return Container(
      height: 70,
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          // Clear All Action
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              onTap: () => notifier.clearFilters(),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.red.withAlpha(20),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.red.withAlpha(50),
                    width: 0.5,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.refresh_rounded,
                      size: 14,
                      color: Colors.red,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      context.l10n.clear_filters_short,
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.red,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Mapping ALL active criteria
          ...filter.selectedCategories.map(
            (c) => _buildFilterChip(
              _getLocalizedLabel(context, c),
              () => notifier.toggleCategory(c),
            ),
          ),
          ...filter.selectedBudgets.map(
            (b) => _buildFilterChip(
              _getLocalizedLabel(context, b),
              () => notifier.toggleBudget(b),
            ),
          ),
          ...filter.selectedSeasons.map(
            (s) => _buildFilterChip(
              _getLocalizedLabel(context, s),
              () => notifier.toggleSeason(s),
            ),
          ),
          ...filter.selectedSuitableFor.map(
            (f) => _buildFilterChip(
              _getLocalizedLabel(context, f),
              () => notifier.toggleSuitableFor(f),
            ),
          ),

          if (filter.maxDuration < 14)
            _buildFilterChip(
              context.l10n.days_count(filter.maxDuration),
              () => notifier.setMaxDuration(14),
            ),
        ],
      ),
    );
  }

  String _getLocalizedLabel(BuildContext context, String value) {
    final l10n = context.l10n;
    switch (value.toLowerCase()) {
      case 'biển':
      case 'beach':
      case 'beaches':
      case 'sea':
        return l10n.cat_beach;
      case 'núi':
      case 'mountain':
      case 'mountains':
        return l10n.cat_mountain;
      case 'thành phố':
      case 'city':
      case 'urban':
        return l10n.cat_city;
      case 'văn hóa':
      case 'culture':
      case 'historical':
        return l10n.cat_culture;
      case 'nghỉ dưỡng':
      case 'resort':
      case 'relaxation':
        return l10n.cat_resort;
      case r'$':
      case 'cheap':
      case 'low':
      case 'budget':
        return l10n.budget_cheap;
      case r'$$':
      case 'medium':
      case 'moderate':
        return l10n.budget_medium;
      case r'$$$':
      case 'luxury':
      case 'high':
        return l10n.budget_luxury;
      case 'budget_under_500k':
        return l10n.budget_daily_under_500k;
      case 'budget_500k_to_1_5m':
        return l10n.budget_daily_500k_to_1_5m;
      case 'budget_over_1_5m':
        return l10n.budget_daily_over_1_5m;
      case 'giá rẻ':
        return l10n.budget_cheap;
      case 'trung bình':
        return l10n.budget_medium;
      case 'cao cấp':
        return l10n.budget_luxury;
      case 'gia đình':
      case 'family':
      case 'families':
        return l10n.family;
      case 'cặp đôi':
      case 'couple':
      case 'couples':
        return l10n.couple;
      case 'nhóm bạn':
      case 'friends':
      case 'friend group':
        return l10n.friends;
      case 'solo':
      case 'alone':
      case 'cá nhân':
        return l10n.solo;
      case 'quanh nam':
      case 'quanh năm':
      case 'all year':
      case 'year round':
      case 'all seasons':
        return l10n.flexible;
      case 'xuân':
      case 'spring':
        return l10n.spring;
      case 'hạ':
      case 'summer':
        return l10n.summer;
      case 'thu':
      case 'autumn':
      case 'fall':
        return l10n.autumn;
      case 'đông':
      case 'winter':
        return l10n.winter;
      default:
        return value;
    }
  }

  Widget _buildFilterChip(String label, VoidCallback onDeleted) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InputChip(
        label: Text(label, style: GoogleFonts.beVietnamPro(fontSize: 12)),
        onDeleted: onDeleted,
        deleteIcon: const Icon(Icons.close, size: 14),
        backgroundColor: Colors.blue.withAlpha(20),
        labelStyle: const TextStyle(
          color: Colors.blue,
          fontWeight: FontWeight.bold,
        ),
        side: const BorderSide(color: Colors.blue, width: 0.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }
}
