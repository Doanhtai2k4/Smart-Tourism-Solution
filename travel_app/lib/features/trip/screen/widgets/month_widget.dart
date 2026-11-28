import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/extensions/context_l10n.dart';
import '../../../../shared/models/travel_db_model.dart';
import '../../../../shared/widgets/trip_card.dart';
import '../../utils/month_trip_utils.dart';

class MonthWidget extends StatelessWidget {
  final int thisMonthTrips;
  final int lastMonthTrips;
  final List<TravelDbModel> trips;

  const MonthWidget({
    required this.thisMonthTrips,
    required this.lastMonthTrips,
    required this.trips,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final thisMonth = DateTime(now.year, now.month);
    final lastMonth = DateTime(now.year, now.month - 1);

    return Container(
      constraints: const BoxConstraints(minHeight: 220),
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFe0f7fa), Color(0xFFffffff)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.teal.withAlpha(38),
            spreadRadius: 2,
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.l10n.tripsSummary,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: context.l10n.selectMonth,
                  onPressed: () => _showTripsForMonth(context, thisMonth),
                  icon: const Icon(Icons.calendar_month_outlined),
                  color: Colors.teal,
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 8),
            _monthSummaryRow(
              context,
              icon: Icons.calendar_month,
              label: context.l10n.thisMonth,
              count: thisMonthTrips,
              color: Colors.teal,
              month: thisMonth,
            ),
            const SizedBox(height: 8),
            _monthSummaryRow(
              context,
              icon: Icons.history,
              label: context.l10n.lastMonth,
              count: lastMonthTrips,
              color: Colors.orange,
              month: lastMonth,
            ),
          ],
        ),
      ),
    );
  }

  Widget _monthSummaryRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    required int count,
    required Color color,
    required DateTime month,
  }) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: () => _showTripsForMonth(context, month),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Row(
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$count ${context.l10n.trips}',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: color),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showTripsForMonth(
    BuildContext context,
    DateTime initialMonth,
  ) async {
    var selectedMonth = DateTime(initialMonth.year, initialMonth.month);
    const firstMonth = 1900;
    const lastMonth = 2100;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setModalState) {
          final monthTrips = tripsStartingInMonth(trips, selectedMonth);
          final locale = Localizations.localeOf(sheetContext).toString();
          final monthLabel = DateFormat.yMMMM(locale).format(selectedMonth);
          final isFirstMonth =
              selectedMonth.year == firstMonth && selectedMonth.month == 1;
          final isLastMonth =
              selectedMonth.year == lastMonth && selectedMonth.month == 12;

          return SizedBox(
            height: MediaQuery.of(sheetContext).size.height * 0.8,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: sheetContext.l10n.previousMonth,
                        onPressed: isFirstMonth
                            ? null
                            : () => setModalState(() {
                                selectedMonth = DateTime(
                                  selectedMonth.year,
                                  selectedMonth.month - 1,
                                );
                              }),
                        icon: const Icon(Icons.chevron_left),
                      ),
                      Expanded(
                        child: Text(
                          monthLabel,
                          textAlign: TextAlign.center,
                          style: Theme.of(sheetContext).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                      IconButton(
                        tooltip: sheetContext.l10n.selectMonth,
                        onPressed: () async {
                          final pickedDate = await showDatePicker(
                            context: sheetContext,
                            initialDate: selectedMonth,
                            firstDate: DateTime(firstMonth),
                            lastDate: DateTime(lastMonth, 12, 31),
                            initialDatePickerMode: DatePickerMode.year,
                          );
                          if (pickedDate != null) {
                            setModalState(() {
                              selectedMonth = DateTime(
                                pickedDate.year,
                                pickedDate.month,
                              );
                            });
                          }
                        },
                        icon: const Icon(Icons.calendar_month_outlined),
                      ),
                      IconButton(
                        tooltip: sheetContext.l10n.nextMonth,
                        onPressed: isLastMonth
                            ? null
                            : () => setModalState(() {
                                selectedMonth = DateTime(
                                  selectedMonth.year,
                                  selectedMonth.month + 1,
                                );
                              }),
                        icon: const Icon(Icons.chevron_right),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: monthTrips.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              sheetContext.l10n.noTripsInSelectedMonth,
                              textAlign: TextAlign.center,
                              style: Theme.of(sheetContext).textTheme.bodyLarge,
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                          itemCount: monthTrips.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final trip = monthTrips[index];
                            return TripCard(
                              trip: trip,
                              onTap: () {
                                Navigator.of(sheetContext).pop();
                                context.pushNamed(
                                  'trip',
                                  pathParameters: {'travelId': trip.travelId},
                                );
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
