// Integration test that captures screenshots of demos.
// Run: cd example && flutter test integration_test/demo_screenshot_test.dart -d windows

// ignore_for_file: avoid_print

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:example/main.dart' as app;

import 'screenshot_helper.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('capture Curve Text demo', (tester) async {
    app.main();
    await tester.pumpAndSettle();

    final path = await captureDemo(
      tester,
      chapterTitle: 'Chapter 6: Image Processing',
      demoTitle: 'Make Gray',
      outputName: 'make_gray',
    );

    print('Screenshot saved to: $path');
  });
}
