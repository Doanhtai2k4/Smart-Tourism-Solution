import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_app/features/addtrip/screens/widgets/personal_preference_step.dart';
import 'package:travel_app/l10n/app_localizations.dart';

void main() {
  testWidgets('adds a custom must-visit place without a route assertion', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          locale: Locale('vi'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: _PersonalPreferenceHarness(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final addPlaceButton = find.text('Tự nhập địa điểm muốn ghé');
    await tester.ensureVisible(addPlaceButton);
    await tester.tap(addPlaceButton);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Hồ Gươm');
    await tester.tap(find.text('Thêm'));
    await tester.pumpAndSettle();

    expect(find.text('Hồ Gươm'), findsOneWidget);
  });
}

class _PersonalPreferenceHarness extends StatefulWidget {
  const _PersonalPreferenceHarness();

  @override
  State<_PersonalPreferenceHarness> createState() =>
      _PersonalPreferenceHarnessState();
}

class _PersonalPreferenceHarnessState
    extends State<_PersonalPreferenceHarness> {
  final _requirementsController = TextEditingController();
  List<String> _customPlaces = [];

  @override
  void dispose() {
    _requirementsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PersonalPreferencesStep(
        selectedInterests: const [],
        onInterestsChanged: (_) {},
        selectedCompanion: '',
        onCompanionChanged: (_) {},
        specialRequirementsController: _requirementsController,
        mustVisitPlaceIds: const [],
        onMustVisitPlaceIdsChanged: (_) {},
        customMustVisitPlaces: _customPlaces,
        onCustomMustVisitPlacesChanged: (places) {
          setState(() => _customPlaces = places);
        },
        selectedDestination: 'Ha Noi',
      ),
    );
  }
}
