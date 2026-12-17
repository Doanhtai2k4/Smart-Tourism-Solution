import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_app/features/trip/screen/widgets/budget_card.dart';

void main() {
  testWidgets('shows trip overview instead of a payment-card layout', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BudgetCard(
            budget: '10,000,000',
            budgetType: 'total',
            destination: 'Đà Lạt',
            startDate: DateTime(2026, 12, 12),
            endDate: DateTime(2026, 12, 15),
          ),
        ),
      ),
    );

    expect(find.text('Tổng quan chuyến đi'), findsOneWidget);
    expect(find.text('Đà Lạt'), findsOneWidget);
    expect(find.text('12/12/2026 – 15/12/2026'), findsOneWidget);
    expect(find.text('Cả chuyến'), findsOneWidget);
    expect(find.text('TRAVEL CARD'), findsNothing);
    expect(find.text('VALID DATES / THỜI HẠN'), findsNothing);
  });
}
