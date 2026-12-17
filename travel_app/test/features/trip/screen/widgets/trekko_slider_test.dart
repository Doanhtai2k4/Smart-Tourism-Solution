import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_app/features/trip/screen/widgets/trekko_slider.dart';

void main() {
  testWidgets('keeps the current image stable instead of auto-scrolling', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: TrekkoSlider(
            images: ['image-one', 'image-two'],
            destination: 'Hà Nội',
          ),
        ),
      ),
    );

    final scrollable = tester.state<ScrollableState>(
      find.descendant(
        of: find.byType(PageView),
        matching: find.byType(Scrollable),
      ),
    );
    expect(scrollable.position.pixels, 0);

    await tester.pump(const Duration(seconds: 6));

    expect(tester.takeException(), isNull);
    expect(scrollable.position.pixels, 0);
  });
}
