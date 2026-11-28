import '../../../shared/models/travel_db_model.dart';

bool isDateInMonth(DateTime date, DateTime month) {
  final monthStart = DateTime(month.year, month.month);
  final nextMonthStart = DateTime(month.year, month.month + 1);
  return !date.isBefore(monthStart) && date.isBefore(nextMonthStart);
}

List<TravelDbModel> tripsStartingInMonth(
  Iterable<TravelDbModel> trips,
  DateTime month,
) {
  return trips.where((trip) => isDateInMonth(trip.startDate, month)).toList();
}
