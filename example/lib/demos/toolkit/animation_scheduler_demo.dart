import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

/// Demonstrates AnimationScheduler: build a multi-segment animation sequence,
/// play it with run(), fast-forward with flush(), or cancel with dispose().
/// Each segment drives a visible transformation on the target widget, and
/// an event log shows callback activity in real time.
class AnimationSchedulerDemo extends StatefulWidget {
  static const _maxLogEntries = 50;
  static const _logFontSize = 12.0;
  static const _controlPanelWidth = 260.0;
  static const _stageSize = 200.0;
  static const _boxSize = 80.0;
  static const _boxRadius = 12.0;

  const AnimationSchedulerDemo({super.key});

  @override
  State<AnimationSchedulerDemo> createState() => _AnimationSchedulerDemoState();
}

class _AnimationSchedulerDemoState extends State<AnimationSchedulerDemo>
    with TickerProviderStateMixin {
  AnimationScheduler? _scheduler;
  final _log = <String>[];
  final _scrollController = ScrollController();
  bool _isRunning = false;
  bool _isPaused = false;

  // Animation values that drive the visible widget transforms.
  double _opacity = 0;
  double _slideY = 50; // starts 50px below final position
  double _scale = 1;
  double _glowRadius = 0;
  String _activeSegment = '';

  @override
  void dispose() {
    _scheduler?.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _addLog(String message) {
    setState(() {
      _log.add(message);
      if (_log.length > AnimationSchedulerDemo._maxLogEntries) {
        _log.removeAt(0);
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      }
    });
  }

  void _resetVisuals() {
    _opacity = 0;
    _slideY = 50;
    _scale = 1;
    _glowRadius = 0;
    _activeSegment = '';
  }

  void _buildScheduler() {
    _scheduler?.dispose();
    _resetVisuals();

    final scheduler = AnimationScheduler(this);

    // Segment 1: Fade In — opacity 0 → 1
    final fadeIn = scheduler.addSegment(
      const Duration(milliseconds: 2000),
      'Fade In',
    );
    fadeIn.addOnStart(() {
      _addLog('▶ Fade In started');
      setState(() => _activeSegment = 'Fade In');
    });
    fadeIn.addOnFinish(() => _addLog('✓ Fade In finished'));
    fadeIn.animation.addListener(() {
      setState(() => _opacity = fadeIn.animation.value);
    });

    // Segment 2: Slide Up — translateY 50 → 0
    final slideUp = scheduler.addSegment(
      const Duration(milliseconds: 1500),
      'Slide Up',
    );
    slideUp.addOnStart(() {
      _addLog('▶ Slide Up started');
      setState(() => _activeSegment = 'Slide Up');
    });
    slideUp.addOnFinish(() => _addLog('✓ Slide Up finished'));
    slideUp.animation.addListener(() {
      setState(() => _slideY = 50 * (1 - slideUp.animation.value));
    });

    // Segment 3: Bounce — scale 1.0 → 1.3 → 1.0
    final bounce = scheduler.addSegment(
      const Duration(milliseconds: 2000),
      'Bounce',
    );
    bounce.addOnStart(() {
      _addLog('▶ Bounce started');
      setState(() => _activeSegment = 'Bounce');
    });
    bounce.addOnFinish(() => _addLog('✓ Bounce finished'));
    bounce.animation.addListener(() {
      final t = bounce.animation.value;
      // Ramp up to 1.3 at midpoint, then back to 1.0
      final scale = t < 0.5
          ? 1.0 + 0.3 * (t / 0.5)
          : 1.3 - 0.3 * ((t - 0.5) / 0.5);
      setState(() => _scale = scale);
    });

    // Segment 4: Glow — shadow blur radius 0 → 20
    final glow = scheduler.addSegment(
      const Duration(milliseconds: 1500),
      'Glow',
    );
    glow.addOnStart(() {
      _addLog('▶ Glow started');
      setState(() => _activeSegment = 'Glow');
    });
    glow.addOnFinish(() {
      _addLog('✓ Glow finished');
      setState(() => _activeSegment = '');
    });
    glow.animation.addListener(() {
      setState(() => _glowRadius = 20 * glow.animation.value);
    });

    _scheduler = scheduler;
    _addLog('— Scheduler built: 4 segments, '
        '${scheduler.totalDuration.inMilliseconds}ms total');
  }

  Future<void> _run() async {
    if (_isRunning) return;
    _buildScheduler();
    setState(() => _isRunning = true);
    _addLog('▶ run()');
    await _scheduler!.run();
    _addLog('— run() completed');
    setState(() {
      _isRunning = false;
      _activeSegment = '';
    });
  }

  void _flush() {
    if (_scheduler == null) return;
    _addLog('⏩ flush()');
    _scheduler!.flush();
    setState(() => _isPaused = false);
  }

  void _disposeScheduler() {
    if (_scheduler == null) return;
    _addLog('🗑 dispose()');
    _scheduler!.dispose();
    _scheduler = null;
    setState(() {
      _isRunning = false;
      _isPaused = false;
      _activeSegment = '';
    });
  }

  void _togglePause() {
    if (_scheduler == null) return;
    if (_isPaused) {
      _addLog('▶ resume()');
      _scheduler!.resume();
      setState(() => _isPaused = false);
    } else {
      _addLog('⏸ pause()');
      _scheduler!.pause();
      setState(() => _isPaused = true);
    }
  }

  void _scrub(double value) {
    if (_scheduler == null || !_isPaused) return;
    _scheduler!.currentSegment?.value = value;
  }

  void _clearLog() {
    setState(() {
      _log.clear();
      _resetVisuals();
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Toolkit: Animation Scheduler')),
        body: Row(
          children: [
            Expanded(child: _buildMainPanel()),
            SizedBox(
              width: AnimationSchedulerDemo._controlPanelWidth,
              child: _buildControlPanel(),
            ),
          ],
        ),
      );

  Widget _buildMainPanel() => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildStage(),
            const SizedBox(height: 16),
            const Text('Event Log',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Expanded(child: _buildEventLog()),
          ],
        ),
      );

  Widget _buildStage() => Container(
        width: double.infinity,
        height: AnimationSchedulerDemo._stageSize,
        decoration: BoxDecoration(
          color: Colors.grey[50],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey[300]!),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Active segment label
            Positioned(
              top: 8,
              left: 12,
              child: Text(
                _activeSegment.isNotEmpty ? _activeSegment : 'Press Run',
                style: TextStyle(
                  color: Colors.grey[500],
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            // Animated box
            Transform.translate(
              offset: Offset(0, _slideY),
              child: Transform.scale(
                scale: _scale.clamp(0.01, 2.0),
                child: Opacity(
                  opacity: _opacity.clamp(0.0, 1.0),
                  child: Container(
                    width: AnimationSchedulerDemo._boxSize,
                    height: AnimationSchedulerDemo._boxSize,
                    decoration: BoxDecoration(
                      color: Colors.deepPurple,
                      borderRadius: BorderRadius.circular(
                          AnimationSchedulerDemo._boxRadius),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.deepPurple.withValues(alpha: 0.6),
                          blurRadius: _glowRadius,
                          spreadRadius: _glowRadius / 4,
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: const Icon(Icons.star,
                        color: Colors.white, size: 36),
                  ),
                ),
              ),
            ),
          ],
        ),
      );

  Widget _buildEventLog() => Container(
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey[300]!),
        ),
        child: ListView.builder(
          controller: _scrollController,
          padding: const EdgeInsets.all(8),
          itemCount: _log.length,
          itemBuilder: (_, i) => Text(
            _log[i],
            style: const TextStyle(
              fontFamily: 'Consolas',
              fontSize: AnimationSchedulerDemo._logFontSize,
            ),
          ),
        ),
      );

  Widget _buildScrubSlider() {
    final segment = _scheduler?.currentSegment;
    final enabled = _isPaused && segment != null;
    final value = segment?.value ?? 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          enabled ? 'Scrub: ${segment.name}' : 'Scrub (pause to enable)',
          style: TextStyle(
            fontSize: AnimationSchedulerDemo._logFontSize,
            color: enabled ? null : Colors.grey,
          ),
        ),
        Slider(
          value: value,
          onChanged: enabled ? _scrub : null,
        ),
      ],
    );
  }

  Widget _buildControlPanel() => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Controls',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _isRunning ? null : _run,
              icon: const Icon(Icons.play_arrow),
              label: const Text('Run'),
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: _isRunning ? _togglePause : null,
              icon: Icon(_isPaused ? Icons.play_arrow : Icons.pause),
              label: Text(_isPaused ? 'Resume' : 'Pause'),
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: _isRunning ? _flush : null,
              icon: const Icon(Icons.fast_forward),
              label: const Text('Flush'),
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: _isRunning ? _disposeScheduler : null,
              icon: const Icon(Icons.stop),
              label: const Text('Dispose'),
            ),
            const SizedBox(height: 16),
            _buildScrubSlider(),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _clearLog,
              icon: const Icon(Icons.delete_outline),
              label: const Text('Clear Log'),
            ),
            const Spacer(),
            Text(
              '1. Fade In — 2s\n'
              '2. Slide Up — 1.5s\n'
              '3. Bounce — 2s\n'
              '4. Glow — 1.5s\n\n'
              'Pause to freeze & scrub.\n'
              'Flush jumps to final state.\n'
              'Dispose cancels mid-animation.',
              style: TextStyle(
                fontSize: AnimationSchedulerDemo._logFontSize,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      );
}
