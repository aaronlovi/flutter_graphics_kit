import 'dart:math';

import 'package:flutter/material.dart';

/// Replicates vb_reference/Ch9/QuadMap.frm — demonstrates quadrilateral
/// coordinate mapping. Three quadrilaterals are drawn; clicking inside one
/// computes the parametric (s, t) coordinates and maps them into the other
/// two, drawing corresponding points in each.
class QuadMapDemo extends StatefulWidget {
  static const _title = 'Chapter 9: Image Transitions - Quad Map';
  static const _canvasWidth = 340.0;
  static const _canvasHeight = 300.0;
  static const _pointRadius = 4.0;
  static const _outlineStrokeWidth = 1.5;
  static const _mappedPointStrokeWidth = 2.0;
  static const _labelFontSize = 13.0;
  static const _coordFontSize = 13.0;
  static const _quadLabelFontSize = 11.0;
  static const _quadLabelOffsetY = -12.0;
  static const _nearZeroThreshold = 0.001;
  static const _denomThreshold = 0.01;
  static const _quadCount = 3;

  /// The three quadrilaterals, each defined by four corners (p1, p2, p3, p4).
  /// Winding: p1-p2 is top edge, p3-p4 is bottom edge, p1-p3 is left, p2-p4
  /// is right.
  static const _quads = [
    _Quad(
      Offset(20, 50),
      Offset(120, 30),
      Offset(10, 130),
      Offset(150, 110),
    ),
    _Quad(
      Offset(120, 150),
      Offset(210, 170),
      Offset(100, 240),
      Offset(250, 260),
    ),
    _Quad(
      Offset(200, 20),
      Offset(300, 20),
      Offset(200, 120),
      Offset(300, 120),
    ),
  ];

  static const _quadColors = [
    Color(0xFF1565C0),
    Color(0xFF2E7D32),
    Color(0xFFC62828),
  ];

  static const _quadLabels = ['A', 'B', 'C'];

  const QuadMapDemo({super.key});

  @override
  State<QuadMapDemo> createState() => _QuadMapDemoState();
}

class _QuadMapDemoState extends State<QuadMapDemo> {
  int? _hitQuadIndex;
  double? _s;
  double? _t;
  List<Offset>? _mappedPoints;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(QuadMapDemo._title)),
    body: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCoordLabel(),
          const SizedBox(height: 8),
          _buildCanvas(),
          const SizedBox(height: 8),
          _buildDescription(),
        ],
      ),
    ),
  );

  void _onTapDown(TapDownDetails details) {
    final pos = details.localPosition;

    for (var i = 0; i < QuadMapDemo._quadCount; i++) {
      final result = _pointsToST(pos, QuadMapDemo._quads[i]);
      if (result == null) continue;

      final (s, t) = result;
      final mapped = <Offset>[];
      for (var j = 0; j < QuadMapDemo._quadCount; j++) {
        mapped.add(_stToPoint(s, t, QuadMapDemo._quads[j]));
      }
      setState(() {
        _hitQuadIndex = i;
        _s = s;
        _t = t;
        _mappedPoints = mapped;
      });
      return;
    }

    // Point not in any quadrilateral.
    setState(() {
      _hitQuadIndex = null;
      _s = null;
      _t = null;
      _mappedPoints = null;
    });
  }

  Widget _buildCoordLabel() {
    final sText = _s != null ? _s!.toStringAsFixed(2) : '--';
    final tText = _t != null ? _t!.toStringAsFixed(2) : '--';
    final quadText =
        _hitQuadIndex != null
            ? QuadMapDemo._quadLabels[_hitQuadIndex!]
            : '--';
    return Text(
      'Quad: $quadText    S: $sText    T: $tText',
      style: const TextStyle(fontSize: QuadMapDemo._coordFontSize),
    );
  }

  Widget _buildCanvas() => GestureDetector(
    onTapDown: _onTapDown,
    child: Container(
      width: QuadMapDemo._canvasWidth,
      height: QuadMapDemo._canvasHeight,
      decoration: BoxDecoration(
        border: Border.all(),
        color: Colors.white,
      ),
      child: CustomPaint(
        size: const Size(QuadMapDemo._canvasWidth, QuadMapDemo._canvasHeight),
        painter: _QuadMapPainter(
          quads: QuadMapDemo._quads,
          colors: QuadMapDemo._quadColors,
          labels: QuadMapDemo._quadLabels,
          mappedPoints: _mappedPoints,
          hitQuadIndex: _hitQuadIndex,
        ),
      ),
    ),
  );

  Widget _buildDescription() => const Text(
    'Click inside any quadrilateral to compute (S, T) parametric '
    'coordinates and see the corresponding mapped points in the '
    'other quadrilaterals.',
    style: TextStyle(fontSize: QuadMapDemo._labelFontSize),
  );

  /// Converts a point to (s, t) parametric coordinates within a quad.
  /// Returns null if the point is outside the quad.
  static (double s, double t)? _pointsToST(Offset point, _Quad quad) {
    final ax = quad.p2.dx - quad.p1.dx;
    final ay = quad.p2.dy - quad.p1.dy;
    final bx = quad.p4.dx - quad.p3.dx;
    final by = quad.p4.dy - quad.p3.dy;
    final cx = quad.p3.dx - quad.p1.dx;
    final cy = quad.p3.dy - quad.p1.dy;
    final dx = point.dx - quad.p1.dx;
    final dy = point.dy - quad.p1.dy;
    final ex = bx - ax;
    final ey = by - ay;

    final a = -ax * ey + ay * ex;
    final b = ey * dx - dy * ex + ay * cx - ax * cy;
    final c = dx * cy - dy * cx;

    final det = b * b - 4 * a * c;
    if (det < 0) return null;

    double t;
    if (a.abs() < QuadMapDemo._nearZeroThreshold) {
      if (b.abs() < QuadMapDemo._nearZeroThreshold) return null;
      t = -c / b;
    } else {
      t = (-b - sqrt(det)) / (2 * a);
    }

    double s;
    final denom = cx + ex * t;
    if (denom.abs() > QuadMapDemo._denomThreshold) {
      s = (dx - ax * t) / denom;
    } else {
      final denomY = cy + ey * t;
      if (denomY.abs() < QuadMapDemo._denomThreshold) return null;
      s = (dy - ay * t) / denomY;
    }

    if (t < 0 || t > 1 || s < 0 || s > 1) return null;
    return (s, t);
  }

  /// Converts (s, t) parametric coordinates to a point within a quad.
  static Offset _stToPoint(double s, double t, _Quad quad) {
    final xa = quad.p1.dx + t * (quad.p2.dx - quad.p1.dx);
    final ya = quad.p1.dy + t * (quad.p2.dy - quad.p1.dy);
    final xb = quad.p3.dx + t * (quad.p4.dx - quad.p3.dx);
    final yb = quad.p3.dy + t * (quad.p4.dy - quad.p3.dy);
    return Offset(xa + s * (xb - xa), ya + s * (yb - ya));
  }
}

class _Quad {
  final Offset p1;
  final Offset p2;
  final Offset p3;
  final Offset p4;

  const _Quad(this.p1, this.p2, this.p3, this.p4);

  Path get path => Path()
    ..moveTo(p1.dx, p1.dy)
    ..lineTo(p2.dx, p2.dy)
    ..lineTo(p4.dx, p4.dy)
    ..lineTo(p3.dx, p3.dy)
    ..close();

  Offset get center => Offset(
    (p1.dx + p2.dx + p3.dx + p4.dx) / 4,
    (p1.dy + p2.dy + p3.dy + p4.dy) / 4,
  );
}

class _QuadMapPainter extends CustomPainter {
  final List<_Quad> quads;
  final List<Color> colors;
  final List<String> labels;
  final List<Offset>? mappedPoints;
  final int? hitQuadIndex;

  _QuadMapPainter({
    required this.quads,
    required this.colors,
    required this.labels,
    this.mappedPoints,
    this.hitQuadIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    _drawQuadOutlines(canvas);
    _drawQuadLabels(canvas);
    _drawMappedPoints(canvas);
  }

  @override
  bool shouldRepaint(covariant _QuadMapPainter oldDelegate) =>
      oldDelegate.mappedPoints != mappedPoints ||
      oldDelegate.hitQuadIndex != hitQuadIndex;

  void _drawQuadOutlines(Canvas canvas) {
    for (var i = 0; i < quads.length; i++) {
      final paint = Paint()
        ..color = colors[i]
        ..style = PaintingStyle.stroke
        ..strokeWidth = QuadMapDemo._outlineStrokeWidth;
      canvas.drawPath(quads[i].path, paint);
    }
  }

  void _drawQuadLabels(Canvas canvas) {
    for (var i = 0; i < quads.length; i++) {
      final center = quads[i].center;
      final tp = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: TextStyle(
            color: colors[i],
            fontSize: QuadMapDemo._quadLabelFontSize,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(
          center.dx - tp.width / 2,
          center.dy + QuadMapDemo._quadLabelOffsetY,
        ),
      );
    }
  }

  void _drawMappedPoints(Canvas canvas) {
    if (mappedPoints == null) return;
    for (var i = 0; i < mappedPoints!.length; i++) {
      final paint = Paint()
        ..color = colors[i]
        ..style = PaintingStyle.stroke
        ..strokeWidth = QuadMapDemo._mappedPointStrokeWidth;
      canvas.drawCircle(
        mappedPoints![i],
        QuadMapDemo._pointRadius,
        paint,
      );
      // Fill for the hit quad's point.
      if (i == hitQuadIndex) {
        canvas.drawCircle(
          mappedPoints![i],
          QuadMapDemo._pointRadius,
          Paint()..color = colors[i],
        );
      }
    }
  }
}
