import 'package:flutter/material.dart';

import 'show_2d_support.dart';

/// Replicates vb_reference/Ch12/Show2D.frm — a 2D scene graph viewer that
/// parses a custom serialization format and renders shapes onto a canvas.
class Show2dDemo extends StatefulWidget {
  static const title = 'Chapter 12: 2D Graphics - Show 2D';

  static const _controlPanelWidth = 280.0;
  static const _errorFontSize = 14.0;
  static const _errorPadding = 16.0;
  static const _textFieldMaxLines = 20;
  static const _textFieldMinLines = 8;
  static const _editorFontSize = 11.0;

  static const _faceScene = '''
TwoDScene(
  TwoDScene(
  TwoDScene(
  TwoDScene(
  TwoDScene(
  TwoDScene(
  TwoDScene(
  )
  TwoDEllipse( DrawWidth(3) DrawStyle(0) ForeColor(0) FillColor(65535) FillStyle(0)
     X1(45) Y1(65) X2(161) Y2(171))
  )
  TwoDRectangle( DrawWidth(1) DrawStyle(0) ForeColor(0) FillColor(16776960) FillStyle(0)
     X1(43) Y1(90) X2(164) Y2(84))
  )
  TwoDRectangle( DrawWidth(1) DrawStyle(0) ForeColor(0) FillColor(16776960) FillStyle(0)
     X1(57) Y1(84) X2(150) Y2(62))
  )
  TwoDRectangle( DrawWidth(1) DrawStyle(0) ForeColor(16777215) FillColor(16777215) FillStyle(0)
     X1(58) Y1(74) X2(149) Y2(83))
  )
  TwoDRectangle( DrawWidth(1) DrawStyle(0) ForeColor(16711680) FillColor(16711680) FillStyle(7)
     X1(57) Y1(74) X2(150) Y2(84))
  )
  TwoDEllipse( DrawWidth(3) DrawStyle(0) ForeColor(0) FillColor(0) FillStyle(1)
     X1(65) Y1(103) X2(134) Y2(155))
  TwoDRectangle( DrawWidth(3) DrawStyle(0) ForeColor(65535) FillColor(65535) FillStyle(0)
     X1(60) Y1(129) X2(144) Y2(98))
  TwoDEllipse( DrawWidth(1) DrawStyle(0) ForeColor(0) FillColor(0) FillStyle(0)
     X1(90) Y1(119) X2(104) Y2(140))
  TwoDEllipse( DrawWidth(1) DrawStyle(0) ForeColor(0) FillColor(16777215) FillStyle(0)
     X1(69) Y1(101) X2(84) Y2(121))
  TwoDEllipse( DrawWidth(1) DrawStyle(0) ForeColor(0) FillColor(16777215) FillStyle(0)
     X1(108) Y1(101) X2(125) Y2(123))
  TwoDEllipse( DrawWidth(1) DrawStyle(0) ForeColor(0) FillColor(0) FillStyle(0)
     X1(71) Y1(109) X2(81) Y2(121))
  TwoDEllipse( DrawWidth(1) DrawStyle(0) ForeColor(0) FillColor(0) FillStyle(0)
     X1(111) Y1(110) X2(122) Y2(123))
  )''';

  static const _starScene = '''
TwoDScene(
  TwoDPolygon( ForeColor(16711680) FillStyle(0) FillColor(65280)
    NumPoints(5)
    X( 105 ) Y( 5 )
    X( 46 ) Y( 186 )
    X( 200 ) Y( 74 )
    X( 10 ) Y( 74 )
    X( 164 ) Y( 186 )
  )
)''';

  static const _mixedScene = '''
TwoDScene(
  TwoDRectangle( DrawWidth(2) ForeColor(0) FillColor(12632256) FillStyle(0)
    X1(10) Y1(10) X2(190) Y2(190))
  TwoDCircle( DrawWidth(2) ForeColor(255) FillColor(16776960) FillStyle(0)
    X(100) Y(100) Radius(60))
  TwoDLine( DrawWidth(1) ForeColor(16711680)
    X1(10) Y1(10) X2(190) Y2(190))
  TwoDLine( DrawWidth(1) ForeColor(16711680)
    X1(190) Y1(10) X2(10) Y2(190))
  TwoDSquare( DrawWidth(2) ForeColor(32768) FillColor(65280) FillStyle(6)
    X(100) Y(100) Width(40))
  TwoDEllipse( DrawWidth(1) ForeColor(8388608) FillColor(16711935) FillStyle(0)
    X1(130) Y1(30) X2(190) Y2(80))
)''';

  static const _presets = [
    (name: 'Face', scene: _faceScene),
    (name: 'Star', scene: _starScene),
    (name: 'Mixed', scene: _mixedScene),
  ];

  const Show2dDemo({super.key});

  @override
  State<Show2dDemo> createState() => _Show2dDemoState();
}

class _Show2dDemoState extends State<Show2dDemo> {
  late TextEditingController _controller;
  int _selectedPreset = 0;
  TwoDNode? _parsedScene;
  String? _parseError;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: Show2dDemo._presets[_selectedPreset].scene,
    );
    _parseScene();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(Show2dDemo.title)),
    body: Row(
      children: [
        SizedBox(
          width: Show2dDemo._controlPanelWidth,
          child: _buildControlPanel(),
        ),
        Expanded(child: _buildCanvas()),
      ],
    ),
  );

  Widget _buildControlPanel() => Padding(
    padding: const EdgeInsets.all(12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Preset Scenes',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (var i = 0; i < Show2dDemo._presets.length; i++)
              ChoiceChip(
                label: Text(Show2dDemo._presets[i].name),
                selected: _selectedPreset == i,
                onSelected: (_) => _selectPreset(i),
              ),
          ],
        ),
        const SizedBox(height: 16),
        const Text(
          'Scene Definition',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: TextField(
            controller: _controller,
            maxLines: Show2dDemo._textFieldMaxLines,
            minLines: Show2dDemo._textFieldMinLines,
            style: const TextStyle(
              fontFamily: 'Consolas',
              fontSize: Show2dDemo._editorFontSize,
            ),
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
        ),
        const SizedBox(height: 8),
        ElevatedButton(onPressed: _parseScene, child: const Text('Render')),
        if (_parseError != null) ...[
          const SizedBox(height: 8),
          Text(
            _parseError!,
            style: TextStyle(
              color: Theme.of(context).colorScheme.error,
              fontSize: Show2dDemo._errorFontSize,
            ),
          ),
        ],
      ],
    ),
  );

  Widget _buildCanvas() {
    if (_parsedScene == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(Show2dDemo._errorPadding),
          child: Text(_parseError ?? 'No scene loaded'),
        ),
      );
    }

    return Container(
      color: Colors.white,
      child: CustomPaint(
        painter: TwoDPainter(scene: _parsedScene!),
        size: Size.infinite,
      ),
    );
  }

  void _selectPreset(int index) {
    setState(() {
      _selectedPreset = index;
      _controller.text = Show2dDemo._presets[index].scene;
    });
    _parseScene();
  }

  void _parseScene() {
    try {
      final scene = TwoDParser.parse(_controller.text);
      setState(() {
        _parsedScene = scene;
        _parseError = null;
      });
    } catch (error) {
      setState(() {
        _parsedScene = null;
        _parseError = error.toString();
      });
    }
  }
}
