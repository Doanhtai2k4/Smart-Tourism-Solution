import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_app/core/enums/trip_status.dart';
import 'package:travel_app/core/enums/trip_type.dart';
import 'package:travel_app/features/addtrip/models/travel_gemini_response.dart';
import 'package:travel_app/features/trip/screen/widgets/user_preferences_section.dart';
import 'package:travel_app/l10n/app_localizations.dart';
import 'package:travel_app/shared/models/travel_db_model.dart';

void main() {
  testWidgets('lays out horizontal preferences inside a vertical trip scroll', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: UserPreferencesSection(trip: _tripWithPreferences()),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}

TravelDbModel _tripWithPreferences() {
  final now = DateTime(2026, 12, 11);
  return TravelDbModel(
    travelId: 'trip-id',
    userId: 'user-id',
    createdAt: now,
    destination: 'Hà Nội',
    destinationLowerCase: 'hà nội',
    startDate: now,
    endDate: now.add(const Duration(days: 1)),
    tripType: TripType.cultural,
    totalDays: 2,
    totalPeople: 1,
    transportationDetails: const TransportationDetails(
      localTransport: '',
      tips: '',
    ),
    status: TripStatus.visited,
    language: 'vi',
    generatedByAi: false,
    companions: 'Bạn bè',
  );
}
