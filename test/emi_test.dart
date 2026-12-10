import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zyn/screens/car_detail_screen.dart' show EmiCalculator;
import 'package:zyn/utils/calculators.dart';
import 'package:zyn/utils/format.dart';

void main() {
  testWidgets('EMI flow: %, amount, months, then monthly EMI and total', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: EmiCalculator(price: 1000000)),
        ),
      ),
    );
    double y(String text) => tester.getTopLeft(find.text(text)).dy;
    final order = [
      'Interest rate',
      'Loan amount',
      'Tenure',
      'Monthly EMI',
      'Total amount',
    ];
    for (var i = 1; i < order.length; i++) {
      expect(y(order[i]), greaterThan(y(order[i - 1])), reason: order[i]);
    }

    // Defaults: 10.5%, 80% of the price, 60 months.
    expect(find.text('₹ 8,00,000'), findsOneWidget);
    expect(find.text('60 months'), findsOneWidget);
    final monthly = emi(principal: 800000, annualRate: 10.5, months: 60);
    expect(find.text('${formatPrice(monthly)} / month'), findsOneWidget);
    expect(find.text(formatPrice(monthly * 60)), findsOneWidget);
    // The old loan / interest line is gone.
    expect(find.textContaining('Total interest'), findsNothing);
  });
}
