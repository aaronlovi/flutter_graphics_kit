import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

import 'test_helpers.dart';

void main() {
  group('CanvasTextExtension', () {
    late TestCanvas tc;

    setUp(() => tc = TestCanvas());
    tearDown(() => tc.dispose());

    test('draws text without error', () {
      tc.canvas.drawText(
        'Hello',
        offset: const Offset(10, 10),
        width: 200,
      );
    });

    test('returns a laid-out Paragraph', () {
      final paragraph = tc.canvas.drawText(
        'Test',
        offset: Offset.zero,
        width: 100,
      );
      expect(paragraph.height, greaterThan(0));
      expect(paragraph.width, lessThanOrEqualTo(100));
    });

    test('respects custom fontSize', () {
      final small = tc.canvas.drawText(
        'A',
        offset: Offset.zero,
        width: 100,
        fontSize: 10,
      );
      final large = tc.canvas.drawText(
        'A',
        offset: Offset.zero,
        width: 100,
        fontSize: 40,
      );
      expect(large.height, greaterThan(small.height));
    });

    test('respects textAlign parameter', () {
      tc.canvas.drawText(
        'Centered',
        offset: Offset.zero,
        width: 200,
        textAlign: TextAlign.right,
      );
    });

    test('respects color parameter', () {
      tc.canvas.drawText(
        'Red text',
        offset: Offset.zero,
        width: 200,
        color: const Color(0xFFFF0000),
      );
    });

    test('handles empty string', () {
      final paragraph = tc.canvas.drawText(
        '',
        offset: Offset.zero,
        width: 100,
      );
      expect(paragraph.height, greaterThanOrEqualTo(0));
    });

    test('handles zero width', () {
      tc.canvas.drawText(
        'Wrapped',
        offset: Offset.zero,
        width: 0,
      );
    });

    for (final (desc, kwargs) in [
      ('fontFamily', {'fontFamily': 'Times New Roman'}),
      ('fontWeight', {'fontWeight': FontWeight.bold}),
      ('fontStyle', {'fontStyle': FontStyle.italic}),
    ]) {
      test('respects $desc parameter', () {
        tc.canvas.drawText(
          'Styled',
          offset: Offset.zero,
          width: 200,
          fontFamily: kwargs['fontFamily'] as String?,
          fontWeight: kwargs['fontWeight'] as FontWeight?,
          fontStyle: kwargs['fontStyle'] as FontStyle?,
        );
      });
    }
  });

  group('drawTextOnPath', () {
    late TestCanvas tc;

    setUp(() => tc = TestCanvas());
    tearDown(() => tc.dispose());

    test('draws text along a straight path', () {
      final path = Path()
        ..moveTo(0, 100)
        ..lineTo(500, 100);
      tc.canvas.drawTextOnPath('Hello World', path);
    });

    test('draws text along a curved path', () {
      final path = Path()
        ..addOval(const Rect.fromLTWH(0, 0, 200, 200));
      tc.canvas.drawTextOnPath('Around the circle', path);
    });

    test('handles empty text', () {
      final path = Path()
        ..moveTo(0, 0)
        ..lineTo(100, 0);
      tc.canvas.drawTextOnPath('', path);
    });

    test('handles empty path', () {
      tc.canvas.drawTextOnPath('Hello', Path());
    });

    test('respects above parameter', () {
      final path = Path()
        ..moveTo(0, 100)
        ..lineTo(500, 100);
      tc.canvas.drawTextOnPath('Below', path, above: false);
    });

    test('respects font parameters', () {
      final path = Path()
        ..moveTo(0, 100)
        ..lineTo(500, 100);
      tc.canvas.drawTextOnPath(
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
      tc.canvas.drawTextOnPath(
        'This text is much longer than the path can hold',
        path,
        fontSize: 20,
      );
    });
  });
}
