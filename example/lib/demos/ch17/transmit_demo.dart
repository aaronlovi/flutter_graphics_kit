import 'dart:math';

import 'package:flutter/material.dart';

import '../../widgets/slider_control.dart';

/// Replicates vb_reference/Ch17/Transmit.frm — interactive Snell's law
/// refraction demo. Click above the boundary to set the incident ray; the
/// transmitted (refracted) ray is computed and drawn below the boundary.
/// Displays sin/cos values and verifies Snell's law identity sin1/sin2 = n2/n1.
class TransmitDemo extends StatefulWidget {
  const TransmitDemo({super.key});

  static const _title = 'Chapter 17: Ray Tracing - Snell\'s Law Transmission';

  // --- Refractive index defaults and bounds ---
  static const _defaultN1 = 1.0;
  static const _defaultN2 = 1.5;
  static const _minN = 0.1;
  static const _maxN = 3.0;
  static const _nDivisions = 29;
  static const _sliderPrecision = 1;

  // --- Drawing constants ---
  static const _rayLength = 100.0;
  static const _normalLength = 100.0;
  static const _boundaryStrokeWidth = 1.5;
  static const _normalStrokeWidth = 1.0;
  static const _rayStrokeWidth = 2.5;
  static const _arrowHeadLength = 10.0;
  static const _arrowHeadAngle = pi / 6;
  static const _labelFontSize = 13.0;
  static const _valueFontSize = 13.0;
  static const _angleLabelFontSize = 11.0;
  static const _angleArcRadius = 30.0;
  static const _totalReflectionFontSize = 14.0;
  static const _angleLabelOffset = 12.0;
  static const _totalReflectionLabelGap = 10.0;
  static const _readoutLabelWidth = 100.0;
  static const _minDistance = 1.0;
  static const _controlPanelWidth = 220.0;
  static const _displayPrecision = 4;
  static const _hintFontSize = 12.0;

  // --- Colors ---
  static const _boundaryColor = Color(0xFF888888);
  static const _normalColor = Color(0xFF666666);
  static const _incidentRayColor = Color(0xFF2196F3);
  static const _transmittedRayColor = Color(0xFFFFC107);
  static const _totalReflectionColor = Color(0xFFF44336);
  static const _angleArcColor = Color(0xFF9C27B0);
  static const _hintColor = Color(0xFF666666);
  static const _medium1Color = Color(0x10448AFF);
  static const _medium2Color = Color(0x10FFC107);

  @override
  State<TransmitDemo> createState() => _TransmitDemoState();
}

class _TransmitDemoState extends State<TransmitDemo> {
  double _n1 = TransmitDemo._defaultN1;
  double _n2 = TransmitDemo._defaultN2;

  /// Incident ray direction as unit vector (pointing from click toward center).
  Offset? _incidentDir;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text(TransmitDemo._title)),
        body: Row(
          children: [
            Expanded(child: _buildCanvas()),
            SizedBox(
              width: TransmitDemo._controlPanelWidth,
              child: _buildControlPanel(),
            ),
          ],
        ),
      );

  Widget _buildCanvas() => LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          return GestureDetector(
            onPanStart: (details) =>
                _handlePointerEvent(details.localPosition, size),
            onPanUpdate: (details) =>
                _handlePointerEvent(details.localPosition, size),
            onTapDown: (details) =>
                _handlePointerEvent(details.localPosition, size),
            child: CustomPaint(
              size: size,
              painter: _TransmitPainter(
                n1: _n1,
                n2: _n2,
                incidentDir: _incidentDir,
              ),
            ),
          );
        },
      );

  Widget _buildControlPanel() => SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SliderControl(
              label: 'n1 (top medium)',
              value: _n1,
              min: TransmitDemo._minN,
              max: TransmitDemo._maxN,
              divisions: TransmitDemo._nDivisions,
              displayValue: _n1.toStringAsFixed(TransmitDemo._sliderPrecision),
              onChanged: (v) => setState(() => _n1 = v),
            ),
            const SizedBox(height: 8),
            SliderControl(
              label: 'n2 (bottom medium)',
              value: _n2,
              min: TransmitDemo._minN,
              max: TransmitDemo._maxN,
              divisions: TransmitDemo._nDivisions,
              displayValue: _n2.toStringAsFixed(TransmitDemo._sliderPrecision),
              onChanged: (v) => setState(() => _n2 = v),
            ),
            const SizedBox(height: 16),
            _buildReadouts(),
            const SizedBox(height: 16),
            Text(
              'Click or drag above the boundary\n'
              'to set the incident ray direction.',
              style: TextStyle(
                fontSize: TransmitDemo._hintFontSize,
                color: TransmitDemo._hintColor,
              ),
            ),
          ],
        ),
      );

  Widget _buildReadouts() {
    if (_incidentDir == null) {
      return const Text('No ray set yet.');
    }

    final result = _computeRefraction(_incidentDir!, _n1, _n2);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _readoutRow('sin(\u03b81)', result.sinTheta1.toStringAsFixed(TransmitDemo._displayPrecision)),
        _readoutRow('sin(\u03b82)', result.totalReflection
            ? 'N/A'
            : result.sinTheta2.toStringAsFixed(TransmitDemo._displayPrecision)),
        const SizedBox(height: 8),
        _readoutRow('sin\u03b81 / sin\u03b82', result.totalReflection
            ? 'N/A'
            : (result.sinTheta1 / result.sinTheta2).toStringAsFixed(TransmitDemo._displayPrecision)),
        _readoutRow('n2 / n1', (_n2 / _n1).toStringAsFixed(TransmitDemo._displayPrecision)),
        if (result.totalReflection)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'Total internal reflection!',
              style: TextStyle(
                fontSize: TransmitDemo._labelFontSize,
                color: TransmitDemo._totalReflectionColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
      ],
    );
  }

  Widget _readoutRow(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            SizedBox(
              width: TransmitDemo._readoutLabelWidth,
              child: Text(
                label,
                style: const TextStyle(fontSize: TransmitDemo._labelFontSize),
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                fontSize: TransmitDemo._valueFontSize,
                fontFamily: 'Consolas',
              ),
            ),
          ],
        ),
      );

  void _handlePointerEvent(Offset position, Size canvasSize) {
    final center = Offset(canvasSize.width / 2, canvasSize.height / 2);
    final dx = position.dx - center.dx;
    final dy = position.dy - center.dy;
    final dist = sqrt(dx * dx + dy * dy);
    if (dist < TransmitDemo._minDistance) return;

    // Normalize to get unit direction from center toward click.
    // Negate to get the incident direction (pointing toward center).
    final dir = Offset(-dx / dist, -dy / dist);

    // Only accept clicks from the upper half (incident ray from above).
    if (dir.dy >= 0) return;

    setState(() => _incidentDir = dir);
  }

  static _RefractionResult _computeRefraction(
    Offset incidentDir,
    double n1,
    double n2,
  ) {
    // Normal points upward (into the first medium).
    const nx = 0.0;
    const ny = -1.0;

    final lx = -incidentDir.dx;
    final ly = -incidentDir.dy;

    final lDotN = lx * nx + ly * ny;
    final cos1 = lDotN.abs();
    final n1OverN2 = n1 / n2;

    final cos2Sq = 1 - (1 - cos1 * cos1) * n1OverN2 * n1OverN2;

    final sinTheta1 = sqrt(1 - cos1 * cos1);

    if (cos2Sq < 0) {
      return _RefractionResult(
        sinTheta1: sinTheta1,
        sinTheta2: 0,
        transmittedDir: null,
        totalReflection: true,
      );
    }

    final cos2 = sqrt(cos2Sq);
    final normalFactor = cos2 - n1OverN2 * cos1;
    final ltx = -n1OverN2 * lx - normalFactor * nx;
    final lty = -n1OverN2 * ly - normalFactor * ny;

    final sinTheta2 = sqrt(1 - cos2 * cos2);

    return _RefractionResult(
      sinTheta1: sinTheta1,
      sinTheta2: sinTheta2,
      transmittedDir: Offset(ltx, lty),
      totalReflection: false,
    );
  }
}

class _RefractionResult {
  final double sinTheta1;
  final double sinTheta2;
  final Offset? transmittedDir;
  final bool totalReflection;

  const _RefractionResult({
    required this.sinTheta1,
    required this.sinTheta2,
    required this.transmittedDir,
    required this.totalReflection,
  });
}

class _TransmitPainter extends CustomPainter {
  final double n1;
  final double n2;
  final Offset? incidentDir;

  _TransmitPainter({
    required this.n1,
    required this.n2,
    required this.incidentDir,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    _drawMedia(canvas, size, center);
    _drawBoundaryAndNormal(canvas, size, center);

    if (incidentDir == null) return;

    _drawIncidentRay(canvas, center);

    final result =
        _TransmitDemoState._computeRefraction(incidentDir!, n1, n2);

    if (result.totalReflection) {
      _drawTotalReflectionLabel(canvas, center);
    } else if (result.transmittedDir != null) {
      _drawTransmittedRay(canvas, center, result.transmittedDir!);
      _drawAngleArcs(canvas, center, result);
    }
  }

  void _drawMedia(Canvas canvas, Size size, Offset center) {
    // Top half — medium 1
    canvas.drawRect(
      Rect.fromLTRB(0, 0, size.width, center.dy),
      Paint()..color = TransmitDemo._medium1Color,
    );
    // Bottom half — medium 2
    canvas.drawRect(
      Rect.fromLTRB(0, center.dy, size.width, size.height),
      Paint()..color = TransmitDemo._medium2Color,
    );
  }

  void _drawBoundaryAndNormal(Canvas canvas, Size size, Offset center) {
    // Horizontal boundary
    canvas.drawLine(
      Offset(0, center.dy),
      Offset(size.width, center.dy),
      Paint()
        ..color = TransmitDemo._boundaryColor
        ..strokeWidth = TransmitDemo._boundaryStrokeWidth
        ..style = PaintingStyle.stroke,
    );

    // Vertical normal (dashed appearance via short line segments)
    final normalPaint = Paint()
      ..color = TransmitDemo._normalColor
      ..strokeWidth = TransmitDemo._normalStrokeWidth
      ..style = PaintingStyle.stroke;

    canvas.drawLine(
      Offset(center.dx, center.dy - TransmitDemo._normalLength),
      center,
      normalPaint,
    );
    canvas.drawLine(
      center,
      Offset(center.dx, center.dy + TransmitDemo._normalLength),
      normalPaint,
    );
  }

  void _drawIncidentRay(Canvas canvas, Offset center) {
    // The incident direction points toward center, so the ray origin is
    // center - incidentDir * rayLength.
    final origin = center - incidentDir! * TransmitDemo._rayLength;
    _drawArrow(
      canvas,
      origin,
      center,
      TransmitDemo._incidentRayColor,
    );
  }

  void _drawTransmittedRay(
    Canvas canvas,
    Offset center,
    Offset transmittedDir,
  ) {
    final endPoint = center + transmittedDir * TransmitDemo._rayLength;
    _drawArrow(
      canvas,
      center,
      endPoint,
      TransmitDemo._transmittedRayColor,
    );
  }

  void _drawArrow(Canvas canvas, Offset from, Offset to, Color color) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = TransmitDemo._rayStrokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(from, to, paint);

    // Arrowhead
    final dir = to - from;
    final len = dir.distance;
    if (len < TransmitDemo._minDistance) return;
    final unitDir = dir / len;
    final perpDir = Offset(-unitDir.dy, unitDir.dx);

    final headLen = TransmitDemo._arrowHeadLength;
    final headAngle = TransmitDemo._arrowHeadAngle;
    final p1 = to - unitDir * headLen + perpDir * headLen * tan(headAngle);
    final p2 = to - unitDir * headLen - perpDir * headLen * tan(headAngle);

    final arrowPath = Path()
      ..moveTo(to.dx, to.dy)
      ..lineTo(p1.dx, p1.dy)
      ..moveTo(to.dx, to.dy)
      ..lineTo(p2.dx, p2.dy);

    canvas.drawPath(arrowPath, paint);
  }

  void _drawAngleArcs(
    Canvas canvas,
    Offset center,
    _RefractionResult result,
  ) {
    final arcPaint = Paint()
      ..color = TransmitDemo._angleArcColor
      ..strokeWidth = TransmitDemo._normalStrokeWidth
      ..style = PaintingStyle.stroke;

    final radius = TransmitDemo._angleArcRadius;

    // Angle of incidence (measured from normal, which is straight up = -pi/2)
    final theta1 = asin(result.sinTheta1.clamp(0.0, 1.0));
    // Determine which side the incident ray comes from
    final incidentAngleFromNormal = incidentDir!.dx > 0 ? theta1 : -theta1;

    // Arc for theta1 (above boundary, from normal upward)
    // Normal is at -pi/2 (straight up). Arc sweeps from normal toward ray.
    final startAngle1 = -pi / 2;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle1,
      incidentAngleFromNormal,
      false,
      arcPaint,
    );

    // Label theta1
    _drawAngleLabel(
      canvas,
      center,
      startAngle1 + incidentAngleFromNormal / 2,
      radius,
      '\u03b81',
    );

    if (result.totalReflection || result.transmittedDir == null) return;

    // Angle of refraction (below boundary)
    final theta2 = asin(result.sinTheta2.clamp(0.0, 1.0));
    final transmittedAngleFromNormal =
        result.transmittedDir!.dx > 0 ? theta2 : -theta2;

    final startAngle2 = pi / 2;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle2,
      -transmittedAngleFromNormal,
      false,
      arcPaint,
    );

    _drawAngleLabel(
      canvas,
      center,
      startAngle2 - transmittedAngleFromNormal / 2,
      radius,
      '\u03b82',
    );
  }

  void _drawAngleLabel(
    Canvas canvas,
    Offset center,
    double angle,
    double radius,
    String label,
  ) {
    const labelOffset = TransmitDemo._angleLabelOffset;
    final pos = center +
        Offset(
          cos(angle) * (radius + labelOffset),
          sin(angle) * (radius + labelOffset),
        );

    final tp = TextPainter(
      text: TextSpan(
        text: label,
        style: const TextStyle(
          fontSize: TransmitDemo._angleLabelFontSize,
          color: TransmitDemo._angleArcColor,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    tp.paint(canvas, pos - Offset(tp.width / 2, tp.height / 2));
  }

  void _drawTotalReflectionLabel(Canvas canvas, Offset center) {
    final tp = TextPainter(
      text: const TextSpan(
        text: 'Total Internal Reflection',
        style: TextStyle(
          fontSize: TransmitDemo._totalReflectionFontSize,
          color: TransmitDemo._totalReflectionColor,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    tp.paint(
      canvas,
      Offset(center.dx - tp.width / 2, center.dy + TransmitDemo._normalLength + TransmitDemo._totalReflectionLabelGap),
    );
  }

  @override
  bool shouldRepaint(covariant _TransmitPainter oldDelegate) =>
      n1 != oldDelegate.n1 ||
      n2 != oldDelegate.n2 ||
      incidentDir != oldDelegate.incidentDir;
}
