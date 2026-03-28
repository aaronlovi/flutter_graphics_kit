import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// Navigates to a demo by chapter title and demo title, waits for it to
/// render, and saves a screenshot.
///
/// Returns the path to the saved screenshot.
Future<String> captureDemo(
  WidgetTester tester, {
  required String chapterTitle,
  required String demoTitle,
  required String outputName,
}) async {
  // Find and tap the chapter expansion tile.
  final chapterFinder = find.text(chapterTitle);
  expect(chapterFinder, findsOneWidget);
  await tester.tap(chapterFinder);
  await tester.pumpAndSettle();

  // Find the demo ListTile and tap it.
  final demoFinder = find.text(demoTitle);
  expect(demoFinder, findsWidgets);
  await tester.tap(demoFinder.last);
  await tester.pumpAndSettle();

  // Wait for the route transition and rendering.
  await tester.pump(const Duration(seconds: 2));
  await tester.pumpAndSettle();

  // Find any RepaintBoundary widget and use its render object.
  final boundaryFinder = find.byType(RepaintBoundary);
  expect(boundaryFinder, findsWidgets);

  // Use the first one — it's typically the root overlay boundary.
  final renderObject =
      tester.renderObject<RenderRepaintBoundary>(boundaryFinder.first);

  final image = await renderObject.toImage(pixelRatio: 2.0);
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png);

  final outputDir = Directory('integration_test/screenshots');
  if (!outputDir.existsSync()) {
    outputDir.createSync(recursive: true);
  }
  final outputPath = '${outputDir.path}/$outputName.png';
  await File(outputPath).writeAsBytes(byteData!.buffer.asUint8List());

  return outputPath;
}
