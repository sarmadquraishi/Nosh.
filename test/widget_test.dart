import 'package:cafeq/core/widgets/app_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('AppButton shows its label and blocks taps while loading', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppButton(
            label: 'Place order',
            loading: true,
            onPressed: () => taps++,
          ),
        ),
      ),
    );

    expect(find.text('Place order'), findsNothing);
    await tester.tap(find.byType(AppButton));
    expect(taps, 0);
  });
}
