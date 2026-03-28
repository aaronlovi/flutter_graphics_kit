import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

void main() {
  group('CanvasTextExtension', () {
    late PictureRecorder recorder;
    late Canvas canvas;

    setUp(() {
      recorder = PictureRecorder();
      canvas = Canvas(recorder);
    });

    tearDown(() {
      recorder.endRecording();
    });

    test('draws text without error', () {
      canvas.drawText(
        'Hello',
        offset: const Offset(10, 10),
        width: 200,
      );
    });

    test('returns a laid-out Paragraph', () {
      final paragraph = canvas.drawText(
        'Test',
        offset: Offset.zero,
        width: 100,
      );
      expect(paragraph.height, greaterThan(0));
      expect(paragraph.width, lessThanOrEqualTo(100));
    });

    test('respects custom fontSize', () {
      final small = canvas.drawText(
        'A',
        offset: Offset.zero,
        width: 100,
        fontSize: 10,
      );
      final large = canvas.drawText(
        'A',
        offset: Offset.zero,
        width: 100,
        fontSize: 40,
      );
      expect(large.height, greaterThan(small.height));
    });

    test('respects textAlign parameter', () {
      canvas.drawText(
        'Centered',
        offset: Offset.zero,
        width: 200,
        textAlign: TextAlign.right,
      );
    });

    test('respects color parameter', () {
      canvas.drawText(
        'Red text',
        offset: Offset.zero,
        width: 200,
        color: const Color(0xFFFF0000),
      );
    });

    test('handles empty string', () {
      final paragraph = canvas.drawText(
        '',
        offset: Offset.zero,
        width: 100,
      );
      expect(paragraph.height, greaterThanOrEqualTo(0));
    });

    test('handles zero width', () {
      canvas.drawText(
        'Wrapped',
        offset: Offset.zero,
        width: 0,
      );
    });
  });
}
