import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:imhealthee/core/services/session_service.dart';
import 'package:imhealthee/core/services/theme_service.dart';
import 'package:imhealthee/data/providers/user_provider.dart';
import 'package:imhealthee/main.dart';

void main() {
  testWidgets('shows auth screen', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    Get.put<SessionService>(SessionService(prefs), permanent: true);
    Get.put<UserProvider>(UserProvider(prefs), permanent: true);
    Get.put<ThemeService>(ThemeService(), permanent: true);

    await tester.pumpWidget(const ImHealtheeApp());

    expect(find.text('ImHealthee'), findsOneWidget);
    expect(find.text('Log in'), findsOneWidget);
  });
}
