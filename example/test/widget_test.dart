import 'package:flutter_test/flutter_test.dart';

import 'package:example/main.dart';

void main() {
  testWidgets('App renders with chapter list', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.text('Graphics Kit Example'), findsOneWidget);
    expect(find.text('Chapter 1: Visual Basics'), findsAtLeastNWidgets(1));
    expect(find.text('Color Scheme'), findsOneWidget);
    expect(find.text('Bar Chart'), findsOneWidget);
  });
}
