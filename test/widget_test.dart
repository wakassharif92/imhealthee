import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:imhealthee/core/widgets/ai_consent_dialog.dart';

void main() {
  testWidgets('shows AI consent dialog content', (WidgetTester tester) async {
    await tester.pumpWidget(
      const GetMaterialApp(
        home: Scaffold(
          body: AIConsentDialog(),
        ),
      ),
    );

    expect(find.text('Allow AI insights?'), findsOneWidget);
    expect(find.text('I agree'), findsOneWidget);
    expect(find.text('Not now'), findsOneWidget);
    expect(find.textContaining('food log text'), findsOneWidget);
  });
}
