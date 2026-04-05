/// Replicates vb_reference/Ch17/ShowFrames.frm — timer-driven playback of
/// pre-rendered animation frames at selectable scales.
///
/// The VB6 original loads 50 pre-rendered ray-traced BMP frames from disk and
/// cycles through them with a Timer control, offering Large/Medium/Small scale
/// options. This Flutter port generates frames procedurally (a rotating 3D-style
/// sphere scene with moving light) and plays them back with the same timer-based
/// approach and scale selection.
library;

import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../widgets/compact_radio_group.dart';

/// Scale options matching the VB6 original's Large/Medium/Small radio buttons.
enum _FrameScale {
  large('Large'),
  medium('Medium'),
  small('Small');

  const _FrameScale(this.label);
  final String label;
}

/// Timer-driven frame animation demo replicating ShowFrames.frm.
class ShowFramesDemo extends StatefulWidget {
  static const _title = 'Chapter 17: Ray Tracing - Show Frames';

  /// Native rendering size for each frame (pixels).
  static const _frameSize = 200.0;

  /// Display sizes for each scale option.
  static const _largeDisplaySize = 400.0;
  static const _mediumDisplaySize = 250.0;
  static const _smallDisplaySize = 150.0;

  /// Total number of animation frames.
  static const _frameCount = 50;

  /// Timer interval in milliseconds (matches VB6's 50ms).
  static const _timerIntervalMs = 50;

  /// Scene rendering constants.
  static const _sphereCount = 3;
  static const _sphereRadius = 30.0;
  static const _orbitRadius = 55.0;
  static const _backgroundTopColor = Color(0xFF1A1A2E);
  static const _backgroundBottomColor = Color(0xFF16213E);
  static const _sphereColors = [
    Color(0xFFE94560),
    Color(0xFF0F3460),
    Color(0xFF00ADB5),
  ];
  static const _highlightColor = Color(0xFFFFFFFF);
  static const _highlightRadiusFraction = 0.25;
  static const _shadowColor = Color(0x44000000);
  static const _shadowOffsetY = 8.0;
  static const _shadowWidthFactor = 2.0;
  static const _shadowHeightFactor = 0.8;
  static const _floorY = 140.0;
  static const _floorLineCount = 6;
  static const _floorAlpha = 40;
  static const _floorStrokeWidth = 1.0;
  static const _orbitDepthFactor = 0.3;
  static const _sphereEdgeAlpha = 180;
  static const _gradientRadiusFactor = 2.0;
  static const _controlPanelWidth = 180.0;
  static const _overlayFontSize = 12.0;
  static const _overlayBackgroundColor = Color(0x99000000);
  static const _overlayTextColor = Color(0xFFFFFFFF);
  static const _overlayPaddingH = 6.0;
  static const _overlayPaddingV = 3.0;
  static const _overlayBorderRadius = 4.0;

  const ShowFramesDemo({super.key});

  @override
  State<ShowFramesDemo> createState() => _ShowFramesDemoState();
}

class _ShowFramesDemoState extends State<ShowFramesDemo> {
  List<ui.Image> _frames = [];
  int _currentFrame = 0;
  _FrameScale _scale = _FrameScale.large;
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
    for (final frame in _frames) {
      frame.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(ShowFramesDemo._title)),
    body: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildControls(),
          const SizedBox(width: 16),
          _buildCanvas(),
        ],
      ),
    ),
  );

  Widget _buildControls() => SizedBox(
    width: ShowFramesDemo._controlPanelWidth,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CompactRadioGroup<_FrameScale>(
          label: 'Scale',
          value: _scale,
          items: _FrameScale.values,
          nameOf: (s) => s.label,
          onChanged: (v) => setState(() => _scale = v),
        ),
        const SizedBox(height: 16),
        _buildPlaybackButton(),
      ],
    ),
  );

  Widget _buildPlaybackButton() => SizedBox(
    width: double.infinity,
    child: ElevatedButton(
      onPressed: _frames.isEmpty || _isGenerating ? null : _togglePlayback,
      child: Text(_timer != null ? 'Stop' : 'Play'),
    ),
  );

  Widget _buildCanvas() {
    final displaySize = _displaySizeForScale(_scale);
    return Column(
      children: [
        Container(
          width: displaySize,
          height: displaySize,
          decoration: BoxDecoration(border: Border.all()),
          child: _buildCanvasContent(displaySize),
        ),
      ],
    );
  }

  Widget _buildCanvasContent(double displaySize) {
    if (_frames.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    return Stack(
      children: [
        RawImage(
          image: _frames[_currentFrame],
          width: displaySize,
          height: displaySize,
          fit: BoxFit.contain,
        ),
        _buildFrameOverlay(),
      ],
    );
  }

  Widget _buildFrameOverlay() => Positioned(
    left: ShowFramesDemo._overlayPaddingH,
    top: ShowFramesDemo._overlayPaddingV,
    child: Container(
      padding: const EdgeInsets.symmetric(
        horizontal: ShowFramesDemo._overlayPaddingH,
        vertical: ShowFramesDemo._overlayPaddingV,
      ),
      decoration: BoxDecoration(
        color: ShowFramesDemo._overlayBackgroundColor,
        borderRadius: BorderRadius.circular(
          ShowFramesDemo._overlayBorderRadius,
        ),
      ),
      child: Text(
        'Frame ${_currentFrame + 1} / ${_frames.length}',
        style: const TextStyle(
          color: ShowFramesDemo._overlayTextColor,
          fontSize: ShowFramesDemo._overlayFontSize,
        ),
      ),
    ),
  );

  double _displaySizeForScale(_FrameScale scale) => switch (scale) {
    _FrameScale.large => ShowFramesDemo._largeDisplaySize,
    _FrameScale.medium => ShowFramesDemo._mediumDisplaySize,
    _FrameScale.small => ShowFramesDemo._smallDisplaySize,
  };

  void _togglePlayback() {
    if (_timer != null) {
      _timer?.cancel();
      _timer = null;
      setState(() {});
    } else {
      setState(() => _currentFrame = 0);
      _timer = Timer.periodic(
        const Duration(milliseconds: ShowFramesDemo._timerIntervalMs),
        (_) => _advanceFrame(),
      );
    }
  }

  void _advanceFrame() {
    setState(() {
      _currentFrame++;
      if (_currentFrame >= _frames.length) {
        _currentFrame = 0;
      }
    });
  }

  Future<void> _generateFrames() async {
    setState(() => _isGenerating = true);

    final oldFrames = _frames;
    final newFrames = <ui.Image>[];

    for (var i = 0; i < ShowFramesDemo._frameCount; i++) {
      final image = await _renderFrame(i);
      if (!mounted) {
        image.dispose();
        for (final f in newFrames) {
          f.dispose();
        }
        return;
      }
      newFrames.add(image);
    }

    for (final frame in oldFrames) {
      frame.dispose();
    }

    setState(() {
      _frames = newFrames;
      _isGenerating = false;
    });
  }

  /// Renders a single frame of the rotating spheres scene.
  Future<ui.Image> _renderFrame(int frameIndex) async {
    final size = ShowFramesDemo._frameSize;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    _drawBackground(canvas, size);
    _drawFloorLines(canvas, size);
    _drawSpheres(canvas, size, frameIndex);

    final picture = recorder.endRecording();
    final image = await picture.toImage(size.toInt(), size.toInt());
    picture.dispose();
    return image;
  }

  void _drawBackground(Canvas canvas, double size) {
    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          ShowFramesDemo._backgroundTopColor,
          ShowFramesDemo._backgroundBottomColor,
        ],
      ).createShader(Rect.fromLTWH(0, 0, size, size));
    canvas.drawRect(Rect.fromLTWH(0, 0, size, size), paint);
  }

  void _drawFloorLines(Canvas canvas, double size) {
    final paint = Paint()
      ..color = const Color(0xFFFFFFFF).withAlpha(ShowFramesDemo._floorAlpha)
      ..strokeWidth = ShowFramesDemo._floorStrokeWidth;
    final spacing = size / (ShowFramesDemo._floorLineCount + 1);
    for (var i = 1; i <= ShowFramesDemo._floorLineCount; i++) {
      final x = i * spacing;
      canvas.drawLine(
        Offset(x, ShowFramesDemo._floorY),
        Offset(x, size),
        paint,
      );
    }
  }

  void _drawSpheres(Canvas canvas, double size, int frameIndex) {
    final center = Offset(size / 2, size / 2);
    final angle = (frameIndex / ShowFramesDemo._frameCount) * 2 * pi;

    // Collect spheres with their z-depth for back-to-front rendering.
    final spheres = <({double x, double y, double z, int colorIndex})>[];
    for (var i = 0; i < ShowFramesDemo._sphereCount; i++) {
      final sphereAngle = angle + i * (2 * pi / ShowFramesDemo._sphereCount);
      final x = center.dx + ShowFramesDemo._orbitRadius * cos(sphereAngle);
      final z = sin(sphereAngle);
      final y = center.dy + ShowFramesDemo._orbitRadius * z * ShowFramesDemo._orbitDepthFactor;
      spheres.add((x: x, y: y, z: z, colorIndex: i));
    }

    // Sort back-to-front (lowest z first).
    spheres.sort((a, b) => a.z.compareTo(b.z));

    for (final sphere in spheres) {
      _drawSingleSphere(canvas, sphere.x, sphere.y, sphere.z, sphere.colorIndex);
    }
  }

  void _drawSingleSphere(
    Canvas canvas,
    double x,
    double y,
    double z,
    int colorIndex,
  ) {
    final radius = ShowFramesDemo._sphereRadius;
    final baseColor = ShowFramesDemo._sphereColors[colorIndex];

    // Shadow on floor.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(x, ShowFramesDemo._floorY + ShowFramesDemo._shadowOffsetY),
        width: radius * ShowFramesDemo._shadowWidthFactor,
        height: radius * ShowFramesDemo._shadowHeightFactor,
      ),
      Paint()..color = ShowFramesDemo._shadowColor,
    );

    // Sphere body with radial gradient for 3D appearance.
    final highlightOffset = Offset(
      x - radius * ShowFramesDemo._highlightRadiusFraction,
      y - radius * ShowFramesDemo._highlightRadiusFraction,
    );
    final spherePaint = Paint()
      ..shader = ui.Gradient.radial(
        highlightOffset,
        radius * ShowFramesDemo._gradientRadiusFactor,
        [ShowFramesDemo._highlightColor, baseColor, baseColor.withAlpha(ShowFramesDemo._sphereEdgeAlpha)],
        [0.0, 0.5, 1.0],
      );
    canvas.drawCircle(Offset(x, y), radius, spherePaint);
  }
}
