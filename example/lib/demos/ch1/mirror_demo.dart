import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Replicates vb_reference/Ch1/Mirror.frm — compares three approaches to
/// horizontally mirroring an image, with timing for each:
/// 1. Pixel-by-pixel copy (like VB's Point/PSet)
/// 2. Pixel-by-pixel with progressive display (like Point/PSet with Refresh)
/// 3. Canvas transform (like VB's PaintPicture with negative width)
class MirrorDemo extends StatefulWidget {
  static const _imageSize = 128;

  const MirrorDemo({super.key});

  @override
  State<MirrorDemo> createState() => _MirrorDemoState();
}

class _MirrorDemoState extends State<MirrorDemo> {
  ui.Image? _sourceImage;
  ui.Image? _psetResult;
  ui.Image? _progressiveResult;
  String _psetTime = '';
  String _progressiveTime = '';
  String _canvasTime = '';
  bool _running = false;

  @override
  void initState() {
    super.initState();
    _generateSourceImage();
  }

  @override
  void dispose() {
    _sourceImage?.dispose();
    _psetResult?.dispose();
    _progressiveResult?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar: _buildAppBar(context), body: _buildBody());
  }

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text('Chapter 1: Visual Basics - Mirror'),
    backgroundColor: Theme.of(context).colorScheme.inversePrimary,
    actions: [_buildMirrorButton()],
  );

  Widget _buildMirrorButton() => TextButton(
    onPressed: _running ? null : _runMirror,
    child: _buildMirrorButtonText(),
  );

  Widget _buildMirrorButtonText() => Text(
    _running ? 'Running...' : 'Mirror',
    style: const TextStyle(color: Colors.black),
  );

  Widget _buildBody() => Padding(
    padding: const EdgeInsets.all(16.0),
    child: Column(
      children: [
        _buildSourceRow(),
        const SizedBox(height: 16),
        Expanded(child: _buildResultsRow()),
      ],
    ),
  );

  Widget _buildSourceRow() => Column(
    children: [
      const Text('Source', style: TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      _buildImageDisplay(_sourceImage),
    ],
  );

  Widget _buildResultsRow() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _buildResultPanel('Pixel-by-pixel', _psetResult, _psetTime),
      const SizedBox(width: 16),
      _buildProgressivePanel(),
      const SizedBox(width: 16),
      _buildCanvasPanel(),
    ],
  );

  Widget _buildResultPanel(String label, ui.Image? image, String time) =>
      Expanded(
        child: Column(
          children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _buildImageDisplay(image),
            const SizedBox(height: 4),
            Text(time),
          ],
        ),
      );

  Widget _buildProgressivePanel() => Expanded(
    child: Column(
      children: [
        const Text(
          'Pixel-by-pixel (progressive)',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        _buildImageDisplay(_progressiveResult),
        const SizedBox(height: 4),
        Text(_progressiveTime),
      ],
    ),
  );

  Widget _buildCanvasPanel() => Expanded(
    child: Column(
      children: [
        const Text(
          'Canvas transform',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        _buildCanvasTransformDisplay(),
        const SizedBox(height: 4),
        Text(_canvasTime),
      ],
    ),
  );

  Widget _buildImageDisplay(ui.Image? image) => SizedBox(
    width: MirrorDemo._imageSize.toDouble(),
    height: MirrorDemo._imageSize.toDouble(),
    child: image != null
        ? RawImage(image: image, fit: BoxFit.none)
        : const SizedBox.shrink(),
  );

  Widget _buildCanvasTransformDisplay() => SizedBox(
    width: MirrorDemo._imageSize.toDouble(),
    height: MirrorDemo._imageSize.toDouble(),
    child: _sourceImage != null && _canvasTime.isNotEmpty
        ? CustomPaint(
            painter: _MirrorPainter(
              source: _sourceImage!,
              onPainted: _onCanvasTransformPainted,
            ),
          )
        : const SizedBox.shrink(),
  );

  Future<void> _generateSourceImage() async {
    final size = MirrorDemo._imageSize;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    // White background.
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble()),
      Paint()..color = Colors.white,
    );

    // Asymmetric shapes so the mirror effect is visible.
    canvas.drawCircle(const Offset(30, 40), 20, Paint()..color = Colors.red);
    canvas.drawRect(
      const Rect.fromLTWH(60, 10, 50, 30),
      Paint()..color = Colors.blue,
    );
    canvas.drawPath(
      Path()
        ..moveTo(20, 80)
        ..lineTo(50, 120)
        ..lineTo(5, 110)
        ..close(),
      Paint()..color = Colors.green,
    );
    canvas.drawRect(
      const Rect.fromLTWH(70, 70, 55, 55),
      Paint()..color = Colors.orange,
    );

    final picture = recorder.endRecording();
    final image = await picture.toImage(size, size);

    if (mounted) {
      setState(() => _sourceImage = image);
    }
  }

  Future<void> _runMirror() async {
    if (_sourceImage == null) return;

    setState(() {
      _running = true;
      _psetResult?.dispose();
      _psetResult = null;
      _progressiveResult?.dispose();
      _progressiveResult = null;
      _psetTime = '';
      _progressiveTime = '';
      _canvasTime = '';
    });

    // Allow the UI to update before starting.
    await Future<void>.delayed(Duration.zero);

    await _runPixelByPixel();
    await _runProgressive();
    _runCanvasTransform();

    setState(() => _running = false);
  }

  Future<void> _runPixelByPixel() async {
    final src = _sourceImage!;
    final size = src.width;
    final srcBytes = await _getPixelBytes(src);
    final dstBytes = Uint8List(srcBytes.length);

    final stopwatch = Stopwatch()..start();
    for (var x = 0; x < size; x++) {
      for (var y = 0; y < size; y++) {
        final srcOffset = (y * size + x) * 4;
        final dstOffset = (y * size + (size - 1 - x)) * 4;
        dstBytes[dstOffset] = srcBytes[srcOffset];
        dstBytes[dstOffset + 1] = srcBytes[srcOffset + 1];
        dstBytes[dstOffset + 2] = srcBytes[srcOffset + 2];
        dstBytes[dstOffset + 3] = srcBytes[srcOffset + 3];
      }
    }
    stopwatch.stop();

    final image = await _imageFromBytes(dstBytes, size, size);
    if (mounted) {
      setState(() {
        _psetResult = image;
        _psetTime =
            '${(stopwatch.elapsedMicroseconds / 1000).toStringAsFixed(3)} ms';
      });
    }
  }

  Future<void> _runProgressive() async {
    final src = _sourceImage!;
    final size = src.width;
    final srcBytes = await _getPixelBytes(src);
    final dstBytes = Uint8List(srcBytes.length);

    final stopwatch = Stopwatch()..start();
    for (var x = 0; x < size; x++) {
      for (var y = 0; y < size; y++) {
        final srcOffset = (y * size + x) * 4;
        final dstOffset = (y * size + (size - 1 - x)) * 4;
        dstBytes[dstOffset] = srcBytes[srcOffset];
        dstBytes[dstOffset + 1] = srcBytes[srcOffset + 1];
        dstBytes[dstOffset + 2] = srcBytes[srcOffset + 2];
        dstBytes[dstOffset + 3] = srcBytes[srcOffset + 3];
      }

      // Update the display every 8 columns.
      if (x % 8 == 7 || x == size - 1) {
        final snapshot = await _imageFromBytes(dstBytes, size, size);
        if (mounted) {
          setState(() {
            _progressiveResult?.dispose();
            _progressiveResult = snapshot;
          });
        }
        await Future<void>.delayed(Duration.zero);
      }
    }
    stopwatch.stop();

    if (mounted) {
      setState(() {
        _progressiveTime =
            '${(stopwatch.elapsedMicroseconds / 1000).toStringAsFixed(3)} ms';
      });
    }
  }

  void _runCanvasTransform() {
    setState(() {
      _canvasTime = 'painting...';
    });
  }

  void _onCanvasTransformPainted(Duration elapsed) {
    if (mounted) {
      setState(() {
        _canvasTime =
            '${(elapsed.inMicroseconds / 1000).toStringAsFixed(3)} ms';
      });
    }
  }

  Future<Uint8List> _getPixelBytes(ui.Image image) async {
    final byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    return byteData!.buffer.asUint8List();
  }

  Future<ui.Image> _imageFromBytes(Uint8List bytes, int w, int h) async {
    final codec = await ui.ImageDescriptor.raw(
      await ui.ImmutableBuffer.fromUint8List(bytes),
      width: w,
      height: h,
      pixelFormat: ui.PixelFormat.rgba8888,
    ).instantiateCodec();
    final frame = await codec.getNextFrame();
    return frame.image;
  }
}

class _MirrorPainter extends CustomPainter {
  final ui.Image source;
  final ValueChanged<Duration>? onPainted;

  _MirrorPainter({required this.source, this.onPainted});

  @override
  void paint(Canvas canvas, Size size) {
    final stopwatch = Stopwatch()..start();

    // Flip horizontally: scale X by -1 and translate to compensate.
    canvas.translate(size.width, 0);
    canvas.scale(-1, 1);
    canvas.drawImage(
      source,
      Offset.zero,
      Paint()..filterQuality = FilterQuality.low,
    );

    stopwatch.stop();
    if (onPainted != null) {
      // Schedule the callback to avoid setState during paint.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        onPainted!(stopwatch.elapsed);
      });
    }
  }

  @override
  bool shouldRepaint(covariant _MirrorPainter oldDelegate) =>
      oldDelegate.source != source;
}
