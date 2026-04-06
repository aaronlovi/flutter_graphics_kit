import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

/// Demonstrates AnimationScheduler: build a multi-segment animation sequence,
/// play it with run(), fast-forward with flush(), or cancel with dispose().
/// An event log shows callback activity in real time.
class AnimationSchedulerDemo extends StatefulWidget {
  static const _maxLogEntries = 50;
  static const _logFontSize = 12.0;
  static const _segmentBarHeight = 32.0;
  static const _segmentBarRadius = 6.0;
  static const _controlPanelWidth = 260.0;

  const AnimationSchedulerDemo({super.key});

  @override
  State<AnimationSchedulerDemo> createState() => _AnimationSchedulerDemoState();
}

class _AnimationSchedulerDemoState extends State<AnimationSchedulerDemo>
    with TickerProviderStateMixin {
  AnimationScheduler? _scheduler;
  final _log = <String>[];
  final _scrollController = ScrollController();

  // Segment animation values for the progress bars.
  final _segmentValues = <String, double>{};
  bool _isRunning = false;

  static const _segmentConfigs = [
    ('fadeIn', Duration(milliseconds: 800), Colors.blue),
    ('slideUp', Duration(milliseconds: 600), Colors.green),
    ('scaleOut', Duration(milliseconds: 1000), Colors.orange),
    ('glow', Duration(milliseconds: 500), Colors.purple),
  ];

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

  void _buildScheduler() {
    _scheduler?.dispose();
    _segmentValues.clear();

    final scheduler = AnimationScheduler(this);
    for (final (name, duration, _) in _segmentConfigs) {
      final segment = scheduler.addSegment(duration, name);
      _segmentValues[name] = 0;

      segment.addOnStart(() => _addLog('▶ $name started'));
      segment.addOnFinish(() => _addLog('✓ $name finished'));
      segment.animation.addListener(() {
        setState(() => _segmentValues[name] = segment.animation.value);
      });
    }
    _scheduler = scheduler;
    _addLog('— Scheduler built with ${_segmentConfigs.length} segments '
        '(${scheduler.totalDuration.inMilliseconds}ms total)');
  }

  Future<void> _run() async {
    if (_scheduler == null || _isRunning) return;
    _buildScheduler();
    setState(() => _isRunning = true);
    _addLog('▶ run() called');
    await _scheduler!.run();
    _addLog('— run() completed');
    setState(() => _isRunning = false);
  }

  void _flush() {
    if (_scheduler == null) return;
    _addLog('⏩ flush() called');
    _scheduler!.flush();
  }

  void _disposeScheduler() {
    if (_scheduler == null) return;
    _addLog('🗑 dispose() called');
    _scheduler!.dispose();
    _scheduler = null;
    setState(() => _isRunning = false);
  }

  void _clearLog() {
    setState(() {
      _log.clear();
      _segmentValues.clear();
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
            const Text('Segment Progress',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ..._segmentConfigs.map((config) {
              final (name, _, color) = config;
              final value = _segmentValues[name] ?? 0;
              return _buildSegmentBar(name, value, color);
            }),
            const SizedBox(height: 16),
            const Text('Event Log',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Expanded(child: _buildEventLog()),
          ],
        ),
      );

  Widget _buildSegmentBar(String name, double value, Color color) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            SizedBox(width: 80, child: Text(name)),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(
                    AnimationSchedulerDemo._segmentBarRadius),
                child: LinearProgressIndicator(
                  value: value,
                  minHeight: AnimationSchedulerDemo._segmentBarHeight,
                  color: color,
                  backgroundColor: color.withValues(alpha: 0.15),
                ),
              ),
            ),
            SizedBox(
              width: 50,
              child: Text(
                '${(value * 100).toInt()}%',
                textAlign: TextAlign.right,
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
            OutlinedButton.icon(
              onPressed: _clearLog,
              icon: const Icon(Icons.delete_outline),
              label: const Text('Clear Log'),
            ),
            const Spacer(),
            Text(
              'Run plays segments sequentially.\n'
              'Flush fast-forwards all remaining.\n'
              'Dispose cancels without callbacks.',
              style: TextStyle(
                fontSize: AnimationSchedulerDemo._logFontSize,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      );
}
