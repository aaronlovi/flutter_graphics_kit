import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';

/// Function that returns the current time.
///
/// Defaults to [DateTime.now] in production. Pass a custom implementation
/// in tests to control time for lag-compensation verification.
typedef Clock = DateTime Function();

/// A single segment in an [AnimationScheduler] sequence.
///
/// Each segment wraps an [AnimationController] that animates from 0 to 1
/// over [duration]. Register [addOnStart] and [addOnFinish] callbacks to
/// react to lifecycle events. Callbacks fire exactly once — even when the
/// segment is [flush]ed (jumped to completion instantly).
///
/// ```dart
/// final segment = scheduler.addSegment(
///   const Duration(milliseconds: 500),
///   'fadeIn',
/// );
/// segment.addOnStart(() => print('fade started'));
/// segment.addOnFinish(() => print('fade done'));
/// ```
final class AnimationSegment {
  /// Creates an [AnimationSegment].
  ///
  /// Throws [ArgumentError] if [name] is empty or [duration] is negative.
  AnimationSegment(
    String name,
    Duration duration,
    TickerProvider vsync,
  ) : _controller = _createController(name, duration, vsync);

  static AnimationController _createController(
    String name,
    Duration duration,
    TickerProvider vsync,
  ) {
    if (name.isEmpty) {
      throw ArgumentError.value(name, 'name', 'must not be empty');
    }
    if (duration.isNegative) {
      throw ArgumentError.value(duration, 'duration', 'must not be negative');
    }
    return AnimationController(
      debugLabel: name,
      duration: duration,
      vsync: vsync,
    );
  }

  final AnimationController _controller;
  final List<VoidCallback> _startCallbacks = [];
  final List<VoidCallback> _finishCallbacks = [];
  bool _isRunning = false;
  bool _isDisposed = false;

  /// The animation value (0 to 1) for this segment.
  Animation<double> get animation => _controller.view;

  /// The current animation value (0.0 to 1.0).
  ///
  /// Read this at any time to get the segment's progress. Set it while the
  /// scheduler is [AnimationScheduler.isPaused] to scrub the animation
  /// to an arbitrary position.
  double get value => _controller.value;
  set value(double v) => _controller.value = v.clamp(0.0, 1.0);

  /// The duration of this segment.
  Duration get duration => _controller.duration ?? Duration.zero;

  /// The debug name for this segment.
  String get name => _controller.debugLabel!;

  /// Whether this segment has been disposed.
  bool get isDisposed => _isDisposed;

  /// Registers a callback that fires when this segment starts playing.
  ///
  /// Callbacks fire exactly once, in the order they were added.
  void addOnStart(VoidCallback callback) => _startCallbacks.add(callback);

  /// Registers a callback that fires when this segment finishes playing.
  ///
  /// Callbacks fire exactly once, in the order they were added.
  void addOnFinish(VoidCallback callback) => _finishCallbacks.add(callback);

  /// Jumps this segment to completion instantly, firing all callbacks.
  ///
  /// After flushing, the segment is disposed and cannot be reused.
  /// Has no effect if the segment is already disposed.
  void flush() {
    if (_isDisposed) return;
    _fireCallbacks(_startCallbacks);
    _controller.value = 1.0;
    _fireCallbacks(_finishCallbacks);
    dispose();
  }

  /// Releases resources held by this segment's [AnimationController].
  ///
  /// Does **not** fire pending callbacks. Use [flush] to complete the
  /// segment with callbacks before disposing.
  void dispose() {
    if (!_isDisposed) {
      _isDisposed = true;
      _controller.dispose();
    }
  }

  @override
  String toString() =>
      'AnimationSegment("$name", ${duration.inMilliseconds}ms)';

  // -- Internal API used by AnimationScheduler --

  /// Drains [callbacks] and fires each one in order.
  static void _fireCallbacks(List<VoidCallback> callbacks) {
    final snapshot = List<VoidCallback>.of(callbacks);
    callbacks.clear();
    for (final cb in snapshot) {
      cb();
    }
  }
}

/// Orchestrates a sequence of [AnimationSegment]s, playing them one after
/// another with lag compensation.
///
/// Use [addSegment] to build up a sequence of named animation segments,
/// then call [run] to play them sequentially. At any point:
/// - [pause] / [resume] to stop and restart the current segment
/// - [flush] to fast-forward all remaining segments to completion
/// - [dispose] to cancel and clean up
///
/// While paused, set [currentSegment]`.value` to scrub the animation
/// to an arbitrary position.
///
/// ## Lag compensation
///
/// Real-time animation can fall behind due to frame drops or scheduling
/// delays. The scheduler tracks wall-clock drift and adjusts each
/// segment's start position so subsequent segments catch up, keeping the
/// overall sequence duration as close to the sum of segment durations as
/// possible.
///
/// ## Testability
///
/// Pass a custom [Clock] function to control time in tests:
///
/// ```dart
/// var now = DateTime(2024);
/// final scheduler = AnimationScheduler(
///   vsync,
///   clock: () => now,
/// );
/// ```
///
/// ## Example
///
/// ```dart
/// final scheduler = AnimationScheduler(vsync);
///
/// final fadeIn = scheduler.addSegment(
///   const Duration(milliseconds: 300),
///   'fadeIn',
/// );
/// fadeIn.addOnStart(() => setState(() => _opacity = 0));
/// fadeIn.addOnFinish(() => setState(() => _opacity = 1));
///
/// final slideUp = scheduler.addSegment(
///   const Duration(milliseconds: 200),
///   'slideUp',
/// );
/// slideUp.addOnFinish(() => setState(() => _offset = Offset.zero));
///
/// await scheduler.run();
/// ```
class AnimationScheduler {
  /// Creates an [AnimationScheduler].
  ///
  /// [vsync] provides the [TickerProvider] for animation controllers.
  /// [clock] defaults to [DateTime.now]; override it in tests to control
  /// lag-compensation timing.
  AnimationScheduler(this._vsync, {Clock? clock})
      : _clock = clock ?? DateTime.now;

  final TickerProvider _vsync;
  final Clock _clock;
  final Queue<AnimationSegment> _segments = Queue<AnimationSegment>();
  bool _isDisposed = false;
  bool _isPaused = false;
  Completer<void>? _resumeCompleter;
  AnimationSegment? _currentSegment;

  /// Lag compensation: the wall-clock time until which lag is being
  /// compensated. While `_clock()` is before this time, [isSilent] is true.
  DateTime _compensateForLagTill = DateTime(0);

  /// Whether this scheduler has been disposed.
  bool get isDisposed => _isDisposed;

  /// Whether the scheduler is currently paused.
  bool get isPaused => _isPaused;

  /// The segment currently being animated by [run], or null if the
  /// scheduler is not running or is between segments.
  ///
  /// While [isPaused], you can scrub the animation by setting
  /// `currentSegment!.value`.
  AnimationSegment? get currentSegment => _currentSegment;

  /// Whether the scheduler is currently compensating for lag.
  ///
  /// True when the scheduler is fast-forwarding through segments to catch
  /// up with wall-clock time after frame drops.
  bool get isSilent => _compensateForLagTill.isAfter(_clock());

  /// The total duration of all pending (not yet started) segments.
  Duration get totalDuration => _pendingSegments.fold(
        Duration.zero,
        (sum, segment) => sum + segment.duration,
      );

  /// Creates and enqueues a new [AnimationSegment].
  ///
  /// If [alwaysCreateNew] is false and a pending segment with the same
  /// [name] already exists, that segment is returned instead.
  ///
  /// Throws [ArgumentError] if [name] is empty or [duration] is negative.
  AnimationSegment addSegment(
    Duration duration,
    String name, {
    bool alwaysCreateNew = true,
  }) {
    if (!alwaysCreateNew) {
      final existing = getSegment(name);
      if (existing != null) return existing;
    }

    final segment = AnimationSegment(name, duration, _vsync);
    _segments.add(segment);
    return segment;
  }

  /// Returns the last pending segment with the given [name], or null.
  AnimationSegment? getSegment(String name) =>
      _pendingSegments.where((s) => s.name == name).lastOrNull;

  /// Returns the next pending segment, creating an empty default if none exist.
  AnimationSegment get nextSegment =>
      _pendingSegments.firstOrNull ?? _addEmptySegment();

  /// Returns the last pending segment, creating an empty default if none exist.
  AnimationSegment get lastSegment =>
      _pendingSegments.lastOrNull ?? _addEmptySegment();

  /// Shortcut for `lastSegment.addOnFinish(callback)`.
  void schedule(VoidCallback callback) => lastSegment.addOnFinish(callback);

  /// Pauses the currently running segment.
  ///
  /// While paused, the animation value stays frozen. You can scrub it
  /// by setting [currentSegment]`.value`. Call [resume] to continue.
  ///
  /// Has no effect if not running, already paused, or disposed.
  void pause() {
    if (_isPaused || _currentSegment == null || _isDisposed) return;
    _isPaused = true;
    _currentSegment!._controller.stop();
  }

  /// Resumes playback after a [pause].
  ///
  /// The current segment continues forward from its current value.
  ///
  /// Has no effect if not paused or disposed.
  void resume() {
    if (!_isPaused || _isDisposed) return;
    _isPaused = false;
    _resumeCompleter?.complete();
  }

  /// Plays all segments sequentially from the start.
  ///
  /// Each segment animates from 0 to 1 over its duration. Lag
  /// compensation adjusts start positions to keep the overall sequence
  /// on time despite frame drops.
  ///
  /// Supports [pause] / [resume] mid-segment. Returns when all segments
  /// have completed, or when the scheduler is [flush]ed or [dispose]d.
  Future<void> run() async {
    final lagCompensationRemaining =
        _compensateForLagTill.difference(_clock());
    var lagMs = math.max(lagCompensationRemaining.inMilliseconds, 0);

    while (!_isDisposed && _segments.isNotEmpty) {
      final segment = _segments.first;

      try {
        segment._isRunning = true;
        _currentSegment = segment;
        AnimationSegment._fireCallbacks(segment._startCallbacks);

        final duration = segment.duration;
        if (duration > Duration.zero) {
          final targetTime = _clock().add(duration);
          final double initialFrom = math.max(
            math.min(lagMs / duration.inMilliseconds.toDouble(), 1),
            segment._controller.value,
          );
          lagMs -= math.min(duration.inMilliseconds, lagMs);

          // Forward with pause/resume support. When paused,
          // controller.stop() throws TickerCanceled. We catch it,
          // wait for resume, then re-enter forward().
          var firstForward = true;
          var pausedMs = 0;
          while (!_isDisposed && segment._controller.value < 1.0) {
            try {
              final from =
                  firstForward ? initialFrom : segment._controller.value;
              firstForward = false;
              await segment._controller.forward(from: from).orCancel;
            } on TickerCanceled {
              if (_isPaused && _segments.contains(segment)) {
                final pauseStart = _clock();
                _resumeCompleter = Completer<void>();
                await _resumeCompleter!.future;
                _resumeCompleter = null;
                pausedMs += _clock().difference(pauseStart).inMilliseconds;
                continue;
              }
              rethrow;
            }
          }

          // Exclude paused time from lag calculation
          final elapsed = _clock().difference(targetTime).inMilliseconds;
          final drift = elapsed - pausedMs;
          if (drift > 0) {
            lagMs += drift;
          }
        }

        // If disposed/flushed while paused, segments were already drained.
        if (_isDisposed || !_segments.contains(segment)) break;

        _currentSegment = null;
        AnimationSegment._fireCallbacks(segment._finishCallbacks);
        _segments.removeFirst();
        segment.dispose();

        _compensateForLagTill =
            _clock().add(Duration(milliseconds: lagMs));
      } on TickerCanceled {
        break;
      } finally {
        if (!segment.isDisposed) {
          segment._isRunning = false;
        }
        if (segment == _currentSegment) {
          _currentSegment = null;
        }
      }
    }
  }

  /// Fast-forwards all remaining segments to completion instantly.
  ///
  /// Every pending segment's [AnimationSegment.addOnStart] and
  /// [AnimationSegment.addOnFinish] callbacks fire immediately, then
  /// each segment is disposed. Resets the lag-compensation timer.
  ///
  /// Has no effect if the scheduler is already disposed or has no segments.
  void flush() {
    if (_isDisposed) return;
    _unblockIfPaused();
    _compensateForLagTill = _clock();
    _currentSegment = null;
    _drainSegments((segment) => segment.flush());
  }

  /// Disposes all segments and prevents further use.
  ///
  /// Does **not** fire pending callbacks. Use [flush] to complete all
  /// segments with callbacks before disposing.
  @mustCallSuper
  void dispose() {
    if (!_isDisposed) {
      _isDisposed = true;
      _unblockIfPaused();
      _currentSegment = null;
      _drainSegments((segment) => segment.dispose());
    }
  }

  // -- Private helpers --

  Iterable<AnimationSegment> get _pendingSegments =>
      _segments.where((s) => !s._isRunning);

  AnimationSegment _addEmptySegment() =>
      addSegment(Duration.zero, 'default');

  void _drainSegments(void Function(AnimationSegment) action) {
    final snapshot = _segments.toList();
    _segments.clear();
    for (final segment in snapshot) {
      action(segment);
    }
  }

  /// Completes the resume completer if we're paused, so the run loop
  /// can unblock and detect flush/dispose.
  void _unblockIfPaused() {
    if (_isPaused) {
      _isPaused = false;
      _resumeCompleter?.complete();
      _resumeCompleter = null;
    }
  }
}
