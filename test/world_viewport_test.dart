import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

void main() {
  // ── WorldViewport ─────────────────────────────────────────────────────────

  group('WorldViewport', () {
    test('worldToScreen maps world corners to screen corners (flipY=true)', () {
      final vp = WorldViewport(const Rect.fromLTRB(0, 0, 10, 10));
      const screen = Size(400, 300);

      // Top-left in world (0,10) maps to screen top-left (0,0)
      expect(
        vp.worldToScreen(const Offset(0, 10), screen),
        const Offset(0, 0),
      );
      // Bottom-right in world (10,0) maps to screen bottom-right (400,300)
      expect(
        vp.worldToScreen(const Offset(10, 0), screen),
        const Offset(400, 300),
      );
      // Bottom-left in world (0,0) maps to screen bottom-left (0,300)
      expect(
        vp.worldToScreen(const Offset(0, 0), screen),
        const Offset(0, 300),
      );
      // Top-right in world (10,10) maps to screen top-right (400,0)
      expect(
        vp.worldToScreen(const Offset(10, 10), screen),
        const Offset(400, 0),
      );
    });

    test('screenToWorld is inverse of worldToScreen (round-trip)', () {
      final vp = WorldViewport(const Rect.fromLTRB(-5, -3, 15, 7));
      const screen = Size(800, 600);

      final worldPoints = [
        const Offset(-5, -3),
        const Offset(15, 7),
        const Offset(5, 2),
        const Offset(0, 0),
      ];

      for (final world in worldPoints) {
        final screenPt = vp.worldToScreen(world, screen);
        final backToWorld = vp.screenToWorld(screenPt, screen);
        expect(backToWorld.dx, closeTo(world.dx, 1e-10),
            reason: 'round-trip X for $world');
        expect(backToWorld.dy, closeTo(world.dy, 1e-10),
            reason: 'round-trip Y for $world');
      }
    });

    test('Y-flip: world-Y-min maps to screen bottom, world-Y-max to top', () {
      final vp = WorldViewport(const Rect.fromLTRB(0, 0, 10, 10));
      const screen = Size(100, 100);

      // World Y=0 (min) should map to screen Y=100 (bottom)
      final bottom = vp.worldToScreen(const Offset(5, 0), screen);
      expect(bottom.dy, 100);

      // World Y=10 (max) should map to screen Y=0 (top)
      final top = vp.worldToScreen(const Offset(5, 10), screen);
      expect(top.dy, 0);
    });

    test('flipY=false: world-Y increases downward like screen', () {
      final vp = WorldViewport(const Rect.fromLTRB(0, 0, 10, 10));
      const screen = Size(100, 100);

      // World Y=0 maps to screen Y=0
      final top = vp.worldToScreen(const Offset(5, 0), screen, flipY: false);
      expect(top.dy, 0);

      // World Y=10 maps to screen Y=100
      final bottom =
          vp.worldToScreen(const Offset(5, 10), screen, flipY: false);
      expect(bottom.dy, 100);
    });

    test('round-trip with flipY=false', () {
      final vp = WorldViewport(const Rect.fromLTRB(0, 0, 10, 10));
      const screen = Size(200, 150);
      const world = Offset(3, 7);

      final screenPt = vp.worldToScreen(world, screen, flipY: false);
      final back = vp.screenToWorld(screenPt, screen, flipY: false);
      expect(back.dx, closeTo(world.dx, 1e-10));
      expect(back.dy, closeTo(world.dy, 1e-10));
    });

    test('xMapper and yMapper return correct RangeMapper instances', () {
      final vp = WorldViewport(const Rect.fromLTRB(10, 20, 30, 40));
      const screen = Size(200, 100);

      final xm = vp.xMapper(screen);
      expect(xm.map(10), 0);
      expect(xm.map(30), 200);
      expect(xm.map(20), 100);

      final ym = vp.yMapper(screen);
      // flipY=true by default: inputMin(20)->height(100), inputMax(40)->0
      expect(ym.map(20), 100);
      expect(ym.map(40), 0);
      expect(ym.map(30), 50);

      final ymNoFlip = vp.yMapper(screen, flipY: false);
      expect(ymNoFlip.map(20), 0);
      expect(ymNoFlip.map(40), 100);
    });

    test('radiusToScreenX and radiusToScreenY scale proportionally', () {
      final vp = WorldViewport(const Rect.fromLTRB(0, 0, 20, 10));
      const screen = Size(400, 300);

      // X: radius 5 out of world width 20, screen width 400 → 100
      expect(vp.radiusToScreenX(5, screen), 100);
      // Y: radius 2 out of world height 10, screen height 300 → 60
      expect(vp.radiusToScreenY(2, screen), 60);
    });

    test('non-square world rect with non-square screen size', () {
      final vp = WorldViewport(const Rect.fromLTRB(-10, -5, 10, 15));
      const screen = Size(600, 400);

      // World width=20, height=20; screen 600×400
      // World (-10,-5) → screen (0, 400) with flipY
      final bl = vp.worldToScreen(const Offset(-10, -5), screen);
      expect(bl.dx, closeTo(0, 1e-10));
      expect(bl.dy, closeTo(400, 1e-10));

      // World (10,15) → screen (600, 0) with flipY
      final tr = vp.worldToScreen(const Offset(10, 15), screen);
      expect(tr.dx, closeTo(600, 1e-10));
      expect(tr.dy, closeTo(0, 1e-10));

      // World centre (0, 5) → screen centre (300, 200)
      final centre = vp.worldToScreen(const Offset(0, 5), screen);
      expect(centre.dx, closeTo(300, 1e-10));
      expect(centre.dy, closeTo(200, 1e-10));
    });

    test('negative world coordinates work correctly', () {
      final vp = WorldViewport(const Rect.fromLTRB(-100, -200, -50, -100));
      const screen = Size(500, 1000);

      // Left edge
      final left = vp.worldToScreen(const Offset(-100, -150), screen);
      expect(left.dx, closeTo(0, 1e-10));
      expect(left.dy, closeTo(500, 1e-10)); // midpoint Y with flipY

      // Right edge
      final right = vp.worldToScreen(const Offset(-50, -150), screen);
      expect(right.dx, closeTo(500, 1e-10));

      // Round-trip
      const world = Offset(-75, -150);
      final back = vp.screenToWorld(vp.worldToScreen(world, screen), screen);
      expect(back.dx, closeTo(world.dx, 1e-10));
      expect(back.dy, closeTo(world.dy, 1e-10));
    });
  });

  // ── clampWorldRect ────────────────────────────────────────────────────────

  group('clampWorldRect', () {
    const bounds = Rect.fromLTRB(0, 0, 100, 100);

    test('rect inside bounds stays unchanged', () {
      const rect = Rect.fromLTRB(20, 20, 80, 80);
      final result = clampWorldRect(rect, bounds);
      expect(result, rect);
    });

    test('rect wider than bounds centres on bounds X axis', () {
      const rect = Rect.fromLTRB(-20, 30, 120, 70);
      final result = clampWorldRect(rect, bounds);
      // Width 140 > bounds width 100 → centred on bounds X (50)
      expect(result.center.dx, closeTo(bounds.center.dx, 1e-10));
      expect(result.width, closeTo(140, 1e-10));
      // Y unchanged
      expect(result.top, closeTo(30, 1e-10));
      expect(result.bottom, closeTo(70, 1e-10));
    });

    test('rect taller than bounds centres on bounds Y axis', () {
      const rect = Rect.fromLTRB(30, -10, 70, 120);
      final result = clampWorldRect(rect, bounds);
      expect(result.center.dy, closeTo(bounds.center.dy, 1e-10));
      expect(result.height, closeTo(130, 1e-10));
      // X unchanged
      expect(result.left, closeTo(30, 1e-10));
      expect(result.right, closeTo(70, 1e-10));
    });

    test('rect shifted left of bounds is pushed right', () {
      const rect = Rect.fromLTRB(-20, 20, 10, 50);
      final result = clampWorldRect(rect, bounds);
      expect(result.left, closeTo(0, 1e-10));
      expect(result.width, closeTo(30, 1e-10));
    });

    test('rect shifted right of bounds is pushed left', () {
      const rect = Rect.fromLTRB(80, 20, 130, 50);
      final result = clampWorldRect(rect, bounds);
      expect(result.right, closeTo(100, 1e-10));
      expect(result.width, closeTo(50, 1e-10));
    });

    test('rect shifted above bounds is pushed down', () {
      const rect = Rect.fromLTRB(20, -30, 50, 10);
      final result = clampWorldRect(rect, bounds);
      expect(result.top, closeTo(0, 1e-10));
      expect(result.height, closeTo(40, 1e-10));
    });

    test('rect shifted below bounds is pushed up', () {
      const rect = Rect.fromLTRB(20, 70, 50, 120);
      final result = clampWorldRect(rect, bounds);
      expect(result.bottom, closeTo(100, 1e-10));
      expect(result.height, closeTo(50, 1e-10));
    });

    test('minWidth enforced', () {
      const rect = Rect.fromLTRB(45, 20, 55, 80);
      const minWidth = 30.0;
      final result = clampWorldRect(rect, bounds, minWidth: minWidth);
      expect(result.width, closeTo(minWidth, 1e-10));
      // Centre preserved
      expect(result.center.dx, closeTo(50, 1e-10));
    });

    test('minHeight enforced', () {
      const rect = Rect.fromLTRB(20, 45, 80, 55);
      const minHeight = 40.0;
      final result = clampWorldRect(rect, bounds, minHeight: minHeight);
      expect(result.height, closeTo(minHeight, 1e-10));
      expect(result.center.dy, closeTo(50, 1e-10));
    });
  });

  // ── fitWorldRectToAspect ──────────────────────────────────────────────────

  group('fitWorldRectToAspect', () {
    test('square world on wide screen expands width', () {
      const rect = Rect.fromLTRB(0, 0, 10, 10);
      const screen = Size(800, 400); // aspect 0.5
      final result = fitWorldRectToAspect(rect, screen);
      // viewAspect = 400/800 = 0.5; worldAspect = 10/10 = 1.0
      // worldAspect > viewAspect → expand width: width = height / viewAspect = 10/0.5 = 20
      expect(result.width, closeTo(20, 1e-10));
      expect(result.height, closeTo(10, 1e-10));
      // Centre preserved
      expect(result.center.dx, closeTo(rect.center.dx, 1e-10));
      expect(result.center.dy, closeTo(rect.center.dy, 1e-10));
    });

    test('square world on tall screen expands height', () {
      const rect = Rect.fromLTRB(0, 0, 10, 10);
      const screen = Size(400, 800); // aspect 2.0
      final result = fitWorldRectToAspect(rect, screen);
      // viewAspect = 800/400 = 2.0; worldAspect = 10/10 = 1.0
      // worldAspect < viewAspect → expand height: height = width * viewAspect = 10*2 = 20
      expect(result.width, closeTo(10, 1e-10));
      expect(result.height, closeTo(20, 1e-10));
      expect(result.center.dx, closeTo(rect.center.dx, 1e-10));
      expect(result.center.dy, closeTo(rect.center.dy, 1e-10));
    });

    test('already-matching aspect returns same rect (centre preserved)', () {
      const rect = Rect.fromLTRB(0, 0, 20, 10);
      const screen = Size(400, 200); // aspect 0.5, same as rect (10/20 = 0.5)
      final result = fitWorldRectToAspect(rect, screen);
      expect(result.width, closeTo(20, 1e-10));
      expect(result.height, closeTo(10, 1e-10));
      expect(result.center.dx, closeTo(rect.center.dx, 1e-10));
      expect(result.center.dy, closeTo(rect.center.dy, 1e-10));
    });

    test('zero-size screen returns rect unchanged', () {
      const rect = Rect.fromLTRB(5, 10, 15, 20);
      expect(fitWorldRectToAspect(rect, Size.zero), rect);
      expect(fitWorldRectToAspect(rect, const Size(0, 100)), rect);
      expect(fitWorldRectToAspect(rect, const Size(100, 0)), rect);
    });
  });
}
