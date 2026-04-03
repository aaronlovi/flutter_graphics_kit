/// Replicates vb_reference/Ch9/IconAnim.frm — animated icon sequences using
/// timer-driven frame cycling. The VB6 original loads .ico frames from a
/// resource file and sets the form's icon on a timer. This Flutter port
/// generates the frames procedurally (ring rotation, flickering flame,
/// traffic signal) and displays them in a canvas, demonstrating three
/// different timer-driven animation strategies.
library;

import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../utils.dart';
import '../../widgets/compact_radio_group.dart';

/// The three icon animation types available.
enum IconAnimType {
  circle('Circle'),
  flame('Flame'),
  signal('Signal');

  const IconAnimType(this.label);
  final String label;
}

/// Animated icon frame sequences driven by a periodic timer.
class IconAnimDemo extends StatefulWidget {
  static const _title = 'Chapter 9: Animation - Icon Anim';
  static const _frameSize = 64.0;
  static const _displaySize = 128.0;
  static const _controlPanelWidth = 180.0;
  static const _ringFrameCount = 8;
  static const _flameFrameCount = 8;
  static const _signalFrameCount = 3;
  static const _ringIntervalMs = 100;
  static const _flameIntervalMs = 100;
  static const _signalDefaultIntervalMs = 1000;
  static const _signalLongIntervalMs = 2000;
  static const _signalGreenIndex = 1;
  static const _borderWidth = 2.0;
  static const _borderColor = Color(0xFF424242);
  static const _frameLabelFontSize = 12.0;
  static const _ringBaseColor = Color(0xFF2196F3);
  static const _ringRadiusFraction = 0.35;
  static const _ringInnerRadiusFraction = 0.15;
  static const _ringGapAngle = 0.8;
  static const _flameBaseWidth = 0.3;
  static const _flameBaseHeight = 0.15;
  static const _flameTipMinY = 0.15;
  static const _flameTipMaxY = 0.35;
  static const _flameMidMinY = 0.3;
  static const _flameMidMaxY = 0.5;
  static const _flameMidXSpread = 0.15;
  static const _flameBottomY = 0.85;
  static const _flameCenterX = 0.5;
  static const _flameOuterColor = Color(0xFFFF6600);
  static const _flameInnerColor = Color(0xFFFFCC00);
  static const _flameInnerScale = 0.5;
  static const _flameInnerControlScale = 0.4;
  static const _flameSeedMultiplier = 37;
  static const _signalBodyWidthFraction = 0.35;
  static const _signalBodyHeightFraction = 0.85;
  static const _signalBorderRadius = 6.0;
  static const _signalBodyColor = Color(0xFF424242);
  static const _signalLightRadiusFraction = 0.11;
  static const _signalDimAlpha = 60;
  static const _signalLitAlpha = 255;
  static const _signalRedColor = Color(0xFFFF0000);
  static const _signalYellowColor = Color(0xFFFFFF00);
  static const _signalGreenColor = Color(0xFF00FF00);
  static const _signalRedCenterY = 0.25;
  static const _signalYellowCenterY = 0.5;
  static const _signalGreenCenterY = 0.75;
  static const _backgroundColor = Color(0xFFFFFFFF);

  const IconAnimDemo({super.key});

  @override
  State<IconAnimDemo> createState() => _IconAnimDemoState();
}

class _IconAnimDemoState extends State<IconAnimDemo> {
  IconAnimType _iconType = IconAnimType.circle;
  List<ui.Image> _frames = [];
  int _currentFrame = 0;
  bool _isGenerating = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _generateFrames();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _disposeFrames(_frames);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(IconAnimDemo._title)),
    body: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildControls(),
          const SizedBox(width: 24),
          _buildDisplay(),
        ],
      ),
    ),
  );

  Widget _buildControls() => SizedBox(
    width: IconAnimDemo._controlPanelWidth,
    child: CompactRadioGroup<IconAnimType>(
      label: 'Icon Type',
      value: _iconType,
      items: IconAnimType.values,
      nameOf: (t) => t.label,
      onChanged: _onIconTypeChanged,
    ),
  );

  Widget _buildDisplay() => Column(
    children: [
      Container(
        width: IconAnimDemo._displaySize,
        height: IconAnimDemo._displaySize,
        decoration: BoxDecoration(
          border: Border.all(
            color: IconAnimDemo._borderColor,
            width: IconAnimDemo._borderWidth,
          ),
        ),
        child: _buildCanvasContent(),
      ),
      const SizedBox(height: 8),
      _buildFrameLabel(),
    ],
  );

  Widget _buildCanvasContent() {
    if (_frames.isEmpty || _isGenerating) {
      return const Center(child: CircularProgressIndicator());
    }
    return RawImage(
      image: _frames[_currentFrame],
      width: IconAnimDemo._displaySize,
      height: IconAnimDemo._displaySize,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.none,
    );
  }

  Widget _buildFrameLabel() => Text(
    _frames.isEmpty
        ? 'Generating...'
        : 'Frame ${_currentFrame + 1} / ${_frames.length}',
    style: const TextStyle(fontSize: IconAnimDemo._frameLabelFontSize),
  );

  void _onIconTypeChanged(IconAnimType type) {
    if (type == _iconType) return;
    setState(() {
      _iconType = type;
      _currentFrame = 0;
    });
    _generateFrames();
  }

  void _startTimer() {
    _timer?.cancel();
    final intervalMs = _currentIntervalMs;
    _timer = Timer.periodic(
      Duration(milliseconds: intervalMs),
      (_) => _advanceFrame(),
    );
  }

  int get _currentIntervalMs => switch (_iconType) {
    IconAnimType.circle => IconAnimDemo._ringIntervalMs,
    IconAnimType.flame => IconAnimDemo._flameIntervalMs,
    IconAnimType.signal => _currentFrame == IconAnimDemo._signalGreenIndex
        ? IconAnimDemo._signalDefaultIntervalMs
        : IconAnimDemo._signalLongIntervalMs,
  };

  void _advanceFrame() {
    if (_frames.isEmpty) return;
    setState(() {
      switch (_iconType) {
        case IconAnimType.circle:
          _currentFrame = (_currentFrame + 1) % _frames.length;
        case IconAnimType.flame:
          _currentFrame = rng.nextInt(_frames.length);
        case IconAnimType.signal:
          _currentFrame = (_currentFrame + 1) % _frames.length;
          // Signal changes interval based on current frame, restart timer.
          _startTimer();
      }
    });
  }

  Future<void> _generateFrames() async {
    _timer?.cancel();
    setState(() => _isGenerating = true);

    final oldFrames = _frames;
    final newFrames = <ui.Image>[];

    final frameCount = switch (_iconType) {
      IconAnimType.circle => IconAnimDemo._ringFrameCount,
      IconAnimType.flame => IconAnimDemo._flameFrameCount,
      IconAnimType.signal => IconAnimDemo._signalFrameCount,
    };

    for (var i = 0; i < frameCount; i++) {
      final image = await _renderFrame(i, frameCount);
      if (!mounted) {
        image.dispose();
        _disposeFrames(newFrames);
        return;
      }
      newFrames.add(image);
    }

    _disposeFrames(oldFrames);

    setState(() {
      _frames = newFrames;
      _isGenerating = false;
      _currentFrame = 0;
    });

    _startTimer();
  }

  Future<ui.Image> _renderFrame(int frameIndex, int totalFrames) async {
    final size = IconAnimDemo._frameSize;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    canvas.drawRect(
      Rect.fromLTWH(0, 0, size, size),
      Paint()..color = IconAnimDemo._backgroundColor,
    );

    switch (_iconType) {
      case IconAnimType.circle:
        _drawRingFrame(canvas, size, frameIndex, totalFrames);
      case IconAnimType.flame:
        _drawFlameFrame(canvas, size, frameIndex);
      case IconAnimType.signal:
        _drawSignalFrame(canvas, size, frameIndex);
    }

    final picture = recorder.endRecording();
    final image = await picture.toImage(size.toInt(), size.toInt());
    picture.dispose();
    return image;
  }

  void _drawRingFrame(Canvas canvas, double size, int frame, int total) {
    final center = Offset(size / 2, size / 2);
    final outerRadius = size * IconAnimDemo._ringRadiusFraction;
    final innerRadius = size * IconAnimDemo._ringInnerRadiusFraction;
    final startAngle =
        (frame / total) * 2 * pi;
    final sweepAngle = 2 * pi - IconAnimDemo._ringGapAngle;

    final paint = Paint()
      ..color = IconAnimDemo._ringBaseColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = outerRadius - innerRadius
      ..strokeCap = StrokeCap.round;

    final arcRadius = (outerRadius + innerRadius) / 2;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: arcRadius),
      startAngle,
      sweepAngle,
      false,
      paint,
    );
  }

  void _drawFlameFrame(Canvas canvas, double size, int frame) {
    final cx = size * IconAnimDemo._flameCenterX;
    final bottomY = size * IconAnimDemo._flameBottomY;
    final baseW = size * IconAnimDemo._flameBaseWidth;
    final baseH = size * IconAnimDemo._flameBaseHeight;

    // Use the frame index as a seed offset for deterministic but varied flames.
    final r = Random(frame * IconAnimDemo._flameSeedMultiplier);

    final tipY = size *
        (IconAnimDemo._flameTipMinY +
            r.nextDouble() *
                (IconAnimDemo._flameTipMaxY - IconAnimDemo._flameTipMinY));
    final midY = size *
        (IconAnimDemo._flameMidMinY +
            r.nextDouble() *
                (IconAnimDemo._flameMidMaxY - IconAnimDemo._flameMidMinY));
    final midXOffset =
        (r.nextDouble() - 0.5) * size * IconAnimDemo._flameMidXSpread;

    // Outer flame (orange-red).
    final outerPath = Path()
      ..moveTo(cx - baseW, bottomY)
      ..quadraticBezierTo(cx - baseW, midY, cx + midXOffset, tipY)
      ..quadraticBezierTo(cx + baseW, midY, cx + baseW, bottomY)
      ..close();

    canvas.drawPath(
      outerPath,
      Paint()
        ..color = IconAnimDemo._flameOuterColor
        ..style = PaintingStyle.fill,
    );

    // Inner flame (yellow), slightly smaller.
    final innerTipY = tipY + baseH;
    final ins = IconAnimDemo._flameInnerScale;
    final ctl = IconAnimDemo._flameInnerControlScale;
    final innerPath = Path()
      ..moveTo(cx - baseW * ins, bottomY - baseH * ins)
      ..quadraticBezierTo(
        cx - baseW * ctl,
        midY + baseH,
        cx + midXOffset * ins,
        innerTipY,
      )
      ..quadraticBezierTo(
        cx + baseW * ctl,
        midY + baseH,
        cx + baseW * ins,
        bottomY - baseH * ins,
      )
      ..close();

    canvas.drawPath(
      innerPath,
      Paint()
        ..color = IconAnimDemo._flameInnerColor
        ..style = PaintingStyle.fill,
    );
  }

  void _drawSignalFrame(Canvas canvas, double size, int activeLight) {
    final bodyW = size * IconAnimDemo._signalBodyWidthFraction;
    final bodyH = size * IconAnimDemo._signalBodyHeightFraction;
    final bodyLeft = (size - bodyW) / 2;
    final bodyTop = (size - bodyH) / 2;

    // Signal body (dark rectangle).
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(bodyLeft, bodyTop, bodyW, bodyH),
        const Radius.circular(IconAnimDemo._signalBorderRadius),
      ),
      Paint()..color = IconAnimDemo._signalBodyColor,
    );

    final lightRadius = size * IconAnimDemo._signalLightRadiusFraction;
    final centerX = size / 2;

    final lights = [
      (y: size * IconAnimDemo._signalRedCenterY, color: IconAnimDemo._signalRedColor),
      (y: size * IconAnimDemo._signalYellowCenterY, color: IconAnimDemo._signalYellowColor),
      (y: size * IconAnimDemo._signalGreenCenterY, color: IconAnimDemo._signalGreenColor),
    ];

    for (var i = 0; i < lights.length; i++) {
      final isActive = i == activeLight;
      final alpha = isActive
          ? IconAnimDemo._signalLitAlpha
          : IconAnimDemo._signalDimAlpha;
      canvas.drawCircle(
        Offset(centerX, lights[i].y),
        lightRadius,
        Paint()..color = lights[i].color.withAlpha(alpha),
      );
    }
  }

  void _disposeFrames(List<ui.Image> frames) {
    for (final frame in frames) {
      frame.dispose();
    }
  }
}
