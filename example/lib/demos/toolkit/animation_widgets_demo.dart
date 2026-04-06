import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

/// Demonstrates the animation widget toolkit: FadingSwitcher, SlidingUnveiler
/// with all four trajectories, IlluminatingUnveiler, and Blender with blend
/// mode selection.
class AnimationWidgetsDemo extends StatefulWidget {
  static const _contentSize = 120.0;
  static const _contentRadius = 12.0;
  static const _sectionSpacing = 24.0;
  static const _labelFontSize = 14.0;
  static const _contentFontSize = 16.0;
  static const _blenderPreviewSize = 150.0;

  const AnimationWidgetsDemo({super.key});

  @override
  State<AnimationWidgetsDemo> createState() => _AnimationWidgetsDemoState();
}

class _AnimationWidgetsDemoState extends State<AnimationWidgetsDemo> {
  bool _fadeVisible = true;
  bool _slideVisible = true;
  bool _illuminateVisible = true;
  int _slideTrajectoryIndex = 0;
  BlendMode _blendMode = BlendMode.multiply;
  double _blendOpacity = 0.7;

  static const _trajectoryNames = ['dropDown', 'tossUp', 'dragLeft', 'dragRight'];
  static final _trajectories = [
    SlidingUnveiler.dropDown,
    SlidingUnveiler.tossUp,
    SlidingUnveiler.dragLeft,
    SlidingUnveiler.dragRight,
  ];

  static const _blendModes = [
    BlendMode.multiply,
    BlendMode.screen,
    BlendMode.overlay,
    BlendMode.colorDodge,
    BlendMode.colorBurn,
    BlendMode.difference,
    BlendMode.softLight,
    BlendMode.hardLight,
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Toolkit: Animation Widgets')),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildFadingSwitcherSection(),
              const SizedBox(height: AnimationWidgetsDemo._sectionSpacing),
              _buildSlidingUnveilerSection(),
              const SizedBox(height: AnimationWidgetsDemo._sectionSpacing),
              _buildIlluminatingSection(),
              const SizedBox(height: AnimationWidgetsDemo._sectionSpacing),
              _buildBlenderSection(),
            ],
          ),
        ),
      );

  Widget _buildFadingSwitcherSection() => _section(
        'FadingSwitcher',
        'Fades between child and zeroWidget',
        Row(
          children: [
            _toggleButton('Toggle', _fadeVisible, (v) {
              setState(() => _fadeVisible = v);
            }),
            const SizedBox(width: 16),
            FadingSwitcher(
              child: _fadeVisible ? _colorBox(Colors.blue, 'Visible') : zeroWidget,
            ),
          ],
        ),
      );

  Widget _buildSlidingUnveilerSection() => _section(
        'SlidingUnveiler',
        'Trajectory: ${_trajectoryNames[_slideTrajectoryIndex]}',
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              children: [
                _toggleButton('Toggle', _slideVisible, (v) {
                  setState(() => _slideVisible = v);
                }),
                ...List.generate(_trajectoryNames.length, (i) {
                  return ChoiceChip(
                    label: Text(_trajectoryNames[i]),
                    selected: _slideTrajectoryIndex == i,
                    onSelected: (_) => setState(() => _slideTrajectoryIndex = i),
                  );
                }),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: AnimationWidgetsDemo._contentSize,
              child: SlidingUnveiler(
                duration: const Duration(milliseconds: 400),
                trajectory: _trajectories[_slideTrajectoryIndex],
                child: _slideVisible
                    ? _colorBox(Colors.green, 'Slide')
                    : zeroWidget,
              ),
            ),
          ],
        ),
      );

  Widget _buildIlluminatingSection() => _section(
        'IlluminatingUnveiler',
        'Three-stage fade: appear → hold → settle to 60%',
        Row(
          children: [
            _toggleButton('Toggle', _illuminateVisible, (v) {
              setState(() => _illuminateVisible = v);
            }),
            const SizedBox(width: 16),
            IlluminatingUnveiler(
              opacity: 0.6,
              duration: const Duration(milliseconds: 800),
              child: _illuminateVisible
                  ? _colorBox(Colors.amber, 'Glow')
                  : zeroWidget,
            ),
          ],
        ),
      );

  Widget _buildBlenderSection() => _section(
        'Blender',
        'Composites child with a BlendMode via saveLayer',
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _blendModes.map((mode) {
                return ChoiceChip(
                  label: Text(mode.name),
                  selected: _blendMode == mode,
                  onSelected: (_) => setState(() => _blendMode = mode),
                );
              }).toList(),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Text('Opacity: '),
                Expanded(
                  child: Slider(
                    value: _blendOpacity,
                    onChanged: (v) => setState(() => _blendOpacity = v),
                  ),
                ),
                Text(_blendOpacity.toStringAsFixed(2)),
              ],
            ),
            const SizedBox(height: 8),
            _buildBlenderPreview(),
          ],
        ),
      );

  Widget _buildBlenderPreview() => SizedBox(
        width: AnimationWidgetsDemo._blenderPreviewSize,
        height: AnimationWidgetsDemo._blenderPreviewSize,
        child: Stack(
          children: [
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.red, Colors.blue],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ),
            Blender(
              blendMode: _blendMode,
              opacity: _blendOpacity,
              child: Container(color: Colors.white),
            ),
          ],
        ),
      );

  Widget _section(String title, String subtitle, Widget content) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  fontSize: AnimationWidgetsDemo._labelFontSize,
                  fontWeight: FontWeight.bold)),
          Text(subtitle,
              style: TextStyle(
                  fontSize: AnimationWidgetsDemo._labelFontSize - 2,
                  color: Colors.grey[600])),
          const SizedBox(height: 8),
          content,
        ],
      );

  Widget _colorBox(Color color, String label) => Container(
        width: AnimationWidgetsDemo._contentSize,
        height: AnimationWidgetsDemo._contentSize,
        decoration: BoxDecoration(
          color: color,
          borderRadius:
              BorderRadius.circular(AnimationWidgetsDemo._contentRadius),
        ),
        alignment: Alignment.center,
        child: Text(label,
            style: const TextStyle(
                color: Colors.white,
                fontSize: AnimationWidgetsDemo._contentFontSize,
                fontWeight: FontWeight.bold)),
      );

  Widget _toggleButton(String label, bool value, ValueChanged<bool> onChanged) =>
      FilterChip(
        label: Text(value ? 'Hide' : 'Show'),
        selected: value,
        onSelected: onChanged,
      );
}
