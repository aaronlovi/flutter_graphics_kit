import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

const _defaultStrokeWidth = 1.0;
const _hatchSpacing = 6.0;
const _sceneMarginFraction = 0.05;

FillPattern vbFillStyleToPattern(int style) => switch (style) {
  0 => FillPattern.solid,
  2 => FillPattern.horizontalLines,
  3 => FillPattern.verticalLines,
  4 => FillPattern.upwardDiagonal,
  5 => FillPattern.downwardDiagonal,
  6 => FillPattern.cross,
  7 => FillPattern.diagonalCross,
  _ => FillPattern.transparent,
};

Color vbColorToFlutter(int oleColor) {
  final b = (oleColor >> 16) & 0xFF;
  final g = (oleColor >> 8) & 0xFF;
  final r = oleColor & 0xFF;
  return Color.fromARGB(255, r, g, b);
}

class DrawProps {
  double strokeWidth = 1.0;
  Color foreColor = const Color(0xFF000000);
  Color fillColor = const Color(0xFF000000);
  FillPattern fillPattern = FillPattern.transparent;

  void applyToken(String name, String value) {
    switch (name) {
      case 'DrawWidth':
        strokeWidth = double.parse(value);
        break;
      case 'ForeColor':
        foreColor = vbColorToFlutter(int.parse(value));
        break;
      case 'FillColor':
        fillColor = vbColorToFlutter(int.parse(value));
        break;
      case 'FillStyle':
        fillPattern = vbFillStyleToPattern(int.parse(value));
        break;
    }
  }
}

sealed class TwoDNode {
  Rect get bounds;
  void draw(Canvas canvas);
}

class TwoDScene extends TwoDNode {
  final List<TwoDNode> children;

  TwoDScene(this.children);

  @override
  Rect get bounds {
    if (children.isEmpty) return Rect.zero;
    var rect = children.first.bounds;
    for (final child in children.skip(1)) {
      rect = rect.expandToInclude(child.bounds);
    }
    return rect;
  }

  @override
  void draw(Canvas canvas) {
    for (final child in children) {
      child.draw(canvas);
    }
  }
}

class TwoDLine extends TwoDNode {
  final DrawProps props;
  final double x1;
  final double y1;
  final double x2;
  final double y2;

  TwoDLine(this.props, this.x1, this.y1, this.x2, this.y2);

  @override
  Rect get bounds => Rect.fromPoints(Offset(x1, y1), Offset(x2, y2));

  @override
  void draw(Canvas canvas) {
    final paint = Paint()
      ..color = props.foreColor
      ..strokeWidth = props.strokeWidth
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(x1, y1), Offset(x2, y2), paint);
  }
}

class TwoDRectangle extends TwoDNode {
  final DrawProps props;
  final double x1;
  final double y1;
  final double x2;
  final double y2;

  TwoDRectangle(this.props, this.x1, this.y1, this.x2, this.y2);

  @override
  Rect get bounds => Rect.fromPoints(Offset(x1, y1), Offset(x2, y2));

  @override
  void draw(Canvas canvas) {
    final rect = bounds;
    _drawFilledRect(canvas, rect, props);
    final strokePaint = Paint()
      ..color = props.foreColor
      ..strokeWidth = props.strokeWidth
      ..style = PaintingStyle.stroke;
    canvas.drawRect(rect, strokePaint);
  }
}

class TwoDEllipse extends TwoDNode {
  final DrawProps props;
  final double x1;
  final double y1;
  final double x2;
  final double y2;

  TwoDEllipse(this.props, this.x1, this.y1, this.x2, this.y2);

  @override
  Rect get bounds => Rect.fromPoints(Offset(x1, y1), Offset(x2, y2));

  @override
  void draw(Canvas canvas) {
    final rect = bounds;
    _drawFilledEllipse(canvas, rect, props);
    final strokePaint = Paint()
      ..color = props.foreColor
      ..strokeWidth = props.strokeWidth
      ..style = PaintingStyle.stroke;
    canvas.drawOval(rect, strokePaint);
  }
}

class TwoDCircle extends TwoDNode {
  final DrawProps props;
  final double cx;
  final double cy;
  final double radius;

  TwoDCircle(this.props, this.cx, this.cy, this.radius);

  @override
  Rect get bounds => Rect.fromCircle(center: Offset(cx, cy), radius: radius);

  @override
  void draw(Canvas canvas) {
    final rect = bounds;
    _drawFilledEllipse(canvas, rect, props);
    final strokePaint = Paint()
      ..color = props.foreColor
      ..strokeWidth = props.strokeWidth
      ..style = PaintingStyle.stroke;
    canvas.drawOval(rect, strokePaint);
  }
}

class TwoDSquare extends TwoDNode {
  final DrawProps props;
  final double cx;
  final double cy;
  final double width;

  TwoDSquare(this.props, this.cx, this.cy, this.width);

  @override
  Rect get bounds {
    final half = width / 2;
    return Rect.fromLTRB(cx - half, cy - half, cx + half, cy + half);
  }

  @override
  void draw(Canvas canvas) {
    final rect = bounds;
    _drawFilledRect(canvas, rect, props);
    final strokePaint = Paint()
      ..color = props.foreColor
      ..strokeWidth = props.strokeWidth
      ..style = PaintingStyle.stroke;
    canvas.drawRect(rect, strokePaint);
  }
}

class TwoDPolygon extends TwoDNode {
  final DrawProps props;
  final List<Offset> points;

  TwoDPolygon(this.props, this.points);

  @override
  Rect get bounds {
    if (points.isEmpty) return Rect.zero;
    var xmin = points.first.dx;
    var xmax = xmin;
    var ymin = points.first.dy;
    var ymax = ymin;
    for (final point in points.skip(1)) {
      xmin = min(xmin, point.dx);
      xmax = max(xmax, point.dx);
      ymin = min(ymin, point.dy);
      ymax = max(ymax, point.dy);
    }
    return Rect.fromLTRB(xmin, ymin, xmax, ymax);
  }

  @override
  void draw(Canvas canvas) {
    if (points.length < 2) return;
    final path = Path()..addPolygon(points, true);
    _drawFilledPath(canvas, path, bounds, props);
    final strokePaint = Paint()
      ..color = props.foreColor
      ..strokeWidth = props.strokeWidth
      ..style = PaintingStyle.stroke;
    canvas.drawPath(path, strokePaint);
  }
}

void _drawFilledRect(Canvas canvas, Rect rect, DrawProps props) {
  if (props.fillPattern == FillPattern.solid) {
    canvas.drawRect(rect, Paint()..color = props.fillColor);
    return;
  }
  if (props.fillPattern == FillPattern.transparent) return;

  canvas.drawFillPattern(
    rect,
    props.fillPattern,
    paint: Paint()
      ..color = props.fillColor
      ..strokeWidth = _defaultStrokeWidth
      ..style = PaintingStyle.stroke,
    spacing: _hatchSpacing,
  );
}

void _drawFilledEllipse(Canvas canvas, Rect rect, DrawProps props) {
  if (props.fillPattern == FillPattern.solid) {
    canvas.drawOval(rect, Paint()..color = props.fillColor);
    return;
  }
  if (props.fillPattern == FillPattern.transparent) return;

  canvas.save();
  canvas.clipPath(Path()..addOval(rect));
  canvas.drawFillPattern(
    rect,
    props.fillPattern,
    paint: Paint()
      ..color = props.fillColor
      ..strokeWidth = _defaultStrokeWidth
      ..style = PaintingStyle.stroke,
    spacing: _hatchSpacing,
  );
  canvas.restore();
}

void _drawFilledPath(Canvas canvas, Path path, Rect bounds, DrawProps props) {
  if (props.fillPattern == FillPattern.solid) {
    canvas.drawPath(path, Paint()..color = props.fillColor);
    return;
  }
  if (props.fillPattern == FillPattern.transparent) return;

  canvas.save();
  canvas.clipPath(path);
  canvas.drawFillPattern(
    bounds,
    props.fillPattern,
    paint: Paint()
      ..color = props.fillColor
      ..strokeWidth = _defaultStrokeWidth
      ..style = PaintingStyle.stroke,
    spacing: _hatchSpacing,
  );
  canvas.restore();
}

class TwoDParser {
  static TwoDNode parse(String text) {
    text = _removeNonPrintables(text);
    final (name, value) = _getNamedToken(text);
    if (name.isEmpty) {
      throw FormatException('No valid scene definition found');
    }
    return _parseNode(name, value);
  }

  static TwoDNode _parseNode(String typeName, String content) {
    switch (typeName) {
      case 'TwoDScene':
        return _parseScene(content);
      case 'TwoDLine':
        return _parseLine(content);
      case 'TwoDRectangle':
        return _parseRectangle(content);
      case 'TwoDEllipse':
        return _parseEllipse(content);
      case 'TwoDCircle':
        return _parseCircle(content);
      case 'TwoDSquare':
        return _parseSquare(content);
      case 'TwoDPolygon':
        return _parsePolygon(content);
      default:
        throw FormatException('Unknown object type: $typeName');
    }
  }

  static TwoDScene _parseScene(String content) {
    final children = <TwoDNode>[];
    var remaining = content.trim();
    while (remaining.isNotEmpty) {
      final (name, value, rest) = _getNamedTokenWithRest(remaining);
      if (name.isEmpty) break;
      children.add(_parseNode(name, value));
      remaining = rest.trim();
    }
    return TwoDScene(children);
  }

  static TwoDLine _parseLine(String content) {
    final props = DrawProps();
    final values = <String, double>{};
    _parseSimpleTokens(content, props, values, ['X1', 'Y1', 'X2', 'Y2']);
    return TwoDLine(
      props,
      values['X1'] ?? 0,
      values['Y1'] ?? 0,
      values['X2'] ?? 0,
      values['Y2'] ?? 0,
    );
  }

  static TwoDRectangle _parseRectangle(String content) {
    final props = DrawProps();
    final values = <String, double>{};
    _parseSimpleTokens(content, props, values, ['X1', 'Y1', 'X2', 'Y2']);
    return TwoDRectangle(
      props,
      values['X1'] ?? 0,
      values['Y1'] ?? 0,
      values['X2'] ?? 0,
      values['Y2'] ?? 0,
    );
  }

  static TwoDEllipse _parseEllipse(String content) {
    final props = DrawProps();
    final values = <String, double>{};
    _parseSimpleTokens(content, props, values, ['X1', 'Y1', 'X2', 'Y2']);
    return TwoDEllipse(
      props,
      values['X1'] ?? 0,
      values['Y1'] ?? 0,
      values['X2'] ?? 0,
      values['Y2'] ?? 0,
    );
  }

  static TwoDCircle _parseCircle(String content) {
    final props = DrawProps();
    final values = <String, double>{};
    _parseSimpleTokens(content, props, values, ['X', 'Y', 'Radius']);
    return TwoDCircle(
      props,
      values['X'] ?? 0,
      values['Y'] ?? 0,
      values['Radius'] ?? 0,
    );
  }

  static TwoDSquare _parseSquare(String content) {
    final props = DrawProps();
    final values = <String, double>{};
    _parseSimpleTokens(content, props, values, ['X', 'Y', 'Width']);
    return TwoDSquare(
      props,
      values['X'] ?? 0,
      values['Y'] ?? 0,
      values['Width'] ?? 0,
    );
  }

  static TwoDPolygon _parsePolygon(String content) {
    final props = DrawProps();
    final xValues = <double>[];
    final yValues = <double>[];
    var remaining = content.trim();

    while (remaining.isNotEmpty) {
      final (name, value, rest) = _getNamedTokenWithRest(remaining);
      if (name.isEmpty) break;
      remaining = rest.trim();

      switch (name) {
        case 'X':
          xValues.add(double.parse(value.trim()));
          break;
        case 'Y':
          yValues.add(double.parse(value.trim()));
          break;
        case 'NumPoints':
          break;
        default:
          props.applyToken(name, value.trim());
          break;
      }
    }

    final count = min(xValues.length, yValues.length);
    final points = [
      for (var i = 0; i < count; i++) Offset(xValues[i], yValues[i]),
    ];
    return TwoDPolygon(props, points);
  }

  static void _parseSimpleTokens(
    String content,
    DrawProps props,
    Map<String, double> values,
    List<String> geometryKeys,
  ) {
    var remaining = content.trim();
    while (remaining.isNotEmpty) {
      final (name, value, rest) = _getNamedTokenWithRest(remaining);
      if (name.isEmpty) break;
      remaining = rest.trim();

      if (geometryKeys.contains(name)) {
        values[name] = double.parse(value.trim());
      } else {
        props.applyToken(name, value.trim());
      }
    }
  }

  static (String, String) _getNamedToken(String text) {
    final (name, value, _) = _getNamedTokenWithRest(text);
    return (name, value);
  }

  static (String, String, String) _getNamedTokenWithRest(String text) {
    final pos1 = text.indexOf('(');
    if (pos1 < 0) return ('', '', '');

    var openParens = 1;
    var pos2 = pos1 + 1;
    while (pos2 < text.length) {
      final ch = text[pos2];
      if (ch == '(') {
        openParens++;
      } else if (ch == ')') {
        openParens--;
        if (openParens == 0) break;
      }
      pos2++;
    }
    if (openParens != 0) {
      throw const FormatException('Unbalanced parentheses in scene definition');
    }

    final name = text.substring(0, pos1).trim();
    final value = text.substring(pos1 + 1, pos2).trim();
    final rest = pos2 + 1 < text.length ? text.substring(pos2 + 1) : '';
    return (name, value, rest.trim());
  }

  static String _removeNonPrintables(String text) {
    final buffer = StringBuffer();
    for (var i = 0; i < text.length; i++) {
      final code = text.codeUnitAt(i);
      buffer.writeCharCode((code >= 0x20 && code <= 0x7E) ? code : 0x20);
    }
    return buffer.toString();
  }
}

class TwoDPainter extends CustomPainter {
  final TwoDNode scene;

  TwoDPainter({required this.scene});

  @override
  void paint(Canvas canvas, Size size) {
    final sceneBounds = scene.bounds;
    if (sceneBounds.isEmpty) return;

    final margin = min(size.width, size.height) * _sceneMarginFraction;
    final availableWidth = size.width - margin * 2;
    final availableHeight = size.height - margin * 2;
    if (availableWidth <= 0 || availableHeight <= 0) return;

    final scale = min(
      availableWidth / sceneBounds.width,
      availableHeight / sceneBounds.height,
    );

    final scaledWidth = sceneBounds.width * scale;
    final scaledHeight = sceneBounds.height * scale;
    final offsetX = (size.width - scaledWidth) / 2 - sceneBounds.left * scale;
    final offsetY = (size.height - scaledHeight) / 2 - sceneBounds.top * scale;

    canvas.save();
    canvas.translate(offsetX, offsetY);
    canvas.scale(scale);
    scene.draw(canvas);
    canvas.restore();
  }

  @override
  bool shouldRepaint(TwoDPainter oldDelegate) => scene != oldDelegate.scene;
}
