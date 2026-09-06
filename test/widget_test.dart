// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:near_link/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Splash screen smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const NearLinkApp(
      initialThemeMode: ThemeMode.system,
      initialLocale: Locale('en', 'US'),
    ));

    // Verify that our splash screen text is present on initial render.
    expect(find.text('NearLink'), findsOneWidget);

    // Cancel or wait out remaining timers to satisfy flutter_test verification
    await tester.pump(const Duration(seconds: 3));
  });
}
