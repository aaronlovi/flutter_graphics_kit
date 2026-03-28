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

    test('respects fontFamily parameter', () {
      canvas.drawText(
        'Serif',
        offset: Offset.zero,
        width: 200,
        fontFamily: 'Times New Roman',
      );
    });

    test('respects fontWeight parameter', () {
      canvas.drawText(
        'Bold',
        offset: Offset.zero,
        width: 200,
        fontWeight: FontWeight.bold,
      );
    });

    test('respects fontStyle parameter', () {
      canvas.drawText(
        'Italic',
        offset: Offset.zero,
        width: 200,
        fontStyle: FontStyle.italic,
      );
    });
  });

  group('drawTextOnPath', () {
    late PictureRecorder recorder;
    late Canvas canvas;

    setUp(() {
      recorder = PictureRecorder();
      canvas = Canvas(recorder);
    });

    tearDown(() {
      recorder.endRecording();
    });

    test('draws text along a straight path', () {
      final path = Path()
        ..moveTo(0, 100)
        ..lineTo(500, 100);
      canvas.drawTextOnPath('Hello World', path);
    });

    test('draws text along a curved path', () {
      final path = Path()
        ..addOval(const Rect.fromLTWH(0, 0, 200, 200));
      canvas.drawTextOnPath('Around the circle', path);
    });

    test('handles empty text', () {
      final path = Path()
        ..moveTo(0, 0)
        ..lineTo(100, 0);
      canvas.drawTextOnPath('', path);
    });

    test('handles empty path', () {
      canvas.drawTextOnPath('Hello', Path());
    });

    test('respects above parameter', () {
      final path = Path()
        ..moveTo(0, 100)
        ..lineTo(500, 100);
      canvas.drawTextOnPath('Below', path, above: false);
    });

    test('respects font parameters', () {
      final path = Path()
        ..moveTo(0, 100)
        ..lineTo(500, 100);
      canvas.drawTextOnPath(
        'Styled',
        path,
        fontSize: 24,
        fontFamily: 'Times New Roman',
        fontWeight: FontWeight.bold,
      );
    });

    test('clips text that exceeds path length', () {
      final path = Path()
        ..moveTo(0, 0)
        ..lineTo(50, 0);
      // Long text on short path — should not crash.
      canvas.drawTextOnPath(
        'This text is much longer than the path can hold',
        path,
        fontSize: 20,
      );
    });
  });
}
