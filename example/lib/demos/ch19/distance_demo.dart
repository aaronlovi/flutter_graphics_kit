import 'package:flutter/material.dart';
import 'package:flutter_graphics_kit/flutter_graphics_kit.dart';

/// Replicates vb_reference/Ch19/Distance.frm — interactive calculator for 3D
/// distance computations: point-to-point, point-to-line, point-to-plane, and
/// line-to-line.
class DistanceDemo extends StatefulWidget {
  const DistanceDemo({super.key});

  static const _title = 'Chapter 19: 3D Geometry - Distance Calculator';

  static const _defaultP1 = (x: 0.0, y: 0.0, z: 0.0);
  static const _defaultP2 = (x: 1.0, y: 1.0, z: 1.0);
  static const _defaultV1 = (x: 0.0, y: 1.0, z: 0.0);
  static const _defaultV2 = (x: 1.0, y: 1.0, z: 1.0);

  static const _resultFractionDigits = 4;
  static const _labelFontSize = 14.0;
  static const _resultFontSize = 16.0;
  static const _sectionHeaderFontSize = 16.0;
  static const _inputFieldWidth = 80.0;
  static const _resultMinWidth = 120.0;
  static const _labelColumnWidth = 30.0;
  static const _resultBorderRadius = 4.0;

  @override
  State<DistanceDemo> createState() => _DistanceDemoState();
}

class _DistanceDemoState extends State<DistanceDemo> {
  late final TextEditingController _p1xCtrl;
  late final TextEditingController _p1yCtrl;
  late final TextEditingController _p1zCtrl;
  late final TextEditingController _p2xCtrl;
  late final TextEditingController _p2yCtrl;
  late final TextEditingController _p2zCtrl;
  late final TextEditingController _v1xCtrl;
  late final TextEditingController _v1yCtrl;
  late final TextEditingController _v1zCtrl;
  late final TextEditingController _v2xCtrl;
  late final TextEditingController _v2yCtrl;
  late final TextEditingController _v2zCtrl;

  String? _pointToPointResult;
  String? _pointToLineResult;
  String? _pointToPlaneResult;
  String? _lineToLineResult;

  @override
  void initState() {
    super.initState();
    _p1xCtrl = TextEditingController(
      text: DistanceDemo._defaultP1.x.toString(),
    );
    _p1yCtrl = TextEditingController(
      text: DistanceDemo._defaultP1.y.toString(),
    );
    _p1zCtrl = TextEditingController(
      text: DistanceDemo._defaultP1.z.toString(),
    );
    _p2xCtrl = TextEditingController(
      text: DistanceDemo._defaultP2.x.toString(),
    );
    _p2yCtrl = TextEditingController(
      text: DistanceDemo._defaultP2.y.toString(),
    );
    _p2zCtrl = TextEditingController(
      text: DistanceDemo._defaultP2.z.toString(),
    );
    _v1xCtrl = TextEditingController(
      text: DistanceDemo._defaultV1.x.toString(),
    );
    _v1yCtrl = TextEditingController(
      text: DistanceDemo._defaultV1.y.toString(),
    );
    _v1zCtrl = TextEditingController(
      text: DistanceDemo._defaultV1.z.toString(),
    );
    _v2xCtrl = TextEditingController(
      text: DistanceDemo._defaultV2.x.toString(),
    );
    _v2yCtrl = TextEditingController(
      text: DistanceDemo._defaultV2.y.toString(),
    );
    _v2zCtrl = TextEditingController(
      text: DistanceDemo._defaultV2.z.toString(),
    );
  }

  @override
  void dispose() {
    _p1xCtrl.dispose();
    _p1yCtrl.dispose();
    _p1zCtrl.dispose();
    _p2xCtrl.dispose();
    _p2yCtrl.dispose();
    _p2zCtrl.dispose();
    _v1xCtrl.dispose();
    _v1yCtrl.dispose();
    _v1zCtrl.dispose();
    _v2xCtrl.dispose();
    _v2yCtrl.dispose();
    _v2zCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(DistanceDemo._title)),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildPointsSection(),
          const SizedBox(height: 16),
          _buildVectorsSection(),
          const SizedBox(height: 24),
          _buildComputationsSection(),
        ],
      ),
    ),
  );

  // ---------------------------------------------------------------------------
  // Input sections
  // ---------------------------------------------------------------------------

  Widget _buildPointsSection() => _buildInputGroup(
    title: 'Points',
    rows: [
      _buildCoordinateRow('P1', _p1xCtrl, _p1yCtrl, _p1zCtrl),
      const SizedBox(height: 8),
      _buildCoordinateRow('P2', _p2xCtrl, _p2yCtrl, _p2zCtrl),
    ],
  );

  Widget _buildVectorsSection() => _buildInputGroup(
    title: 'Vectors',
    rows: [
      _buildCoordinateRow('V1', _v1xCtrl, _v1yCtrl, _v1zCtrl),
      const SizedBox(height: 8),
      _buildCoordinateRow('V2', _v2xCtrl, _v2yCtrl, _v2zCtrl),
    ],
  );

  Widget _buildInputGroup({
    required String title,
    required List<Widget> rows,
  }) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: DistanceDemo._sectionHeaderFontSize,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          ...rows,
        ],
      ),
    ),
  );

  Widget _buildCoordinateRow(
    String label,
    TextEditingController xCtrl,
    TextEditingController yCtrl,
    TextEditingController zCtrl,
  ) => Row(
    children: [
      SizedBox(
        width: DistanceDemo._labelColumnWidth,
        child: Text(
          label,
          style: const TextStyle(
            fontSize: DistanceDemo._labelFontSize,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      const SizedBox(width: 8),
      _buildNumberField('X', xCtrl),
      const SizedBox(width: 8),
      _buildNumberField('Y', yCtrl),
      const SizedBox(width: 8),
      _buildNumberField('Z', zCtrl),
    ],
  );

  Widget _buildNumberField(String label, TextEditingController controller) =>
      SizedBox(
        width: DistanceDemo._inputFieldWidth,
        child: TextField(
          controller: controller,
          decoration: InputDecoration(
            labelText: label,
            isDense: true,
            border: const OutlineInputBorder(),
          ),
          keyboardType: const TextInputType.numberWithOptions(
            decimal: true,
            signed: true,
          ),
        ),
      );

  // ---------------------------------------------------------------------------
  // Computation section
  // ---------------------------------------------------------------------------

  Widget _buildComputationsSection() => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Computations',
            style: const TextStyle(
              fontSize: DistanceDemo._sectionHeaderFontSize,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          _buildComputeRow(
            label: 'P1 to P2',
            result: _pointToPointResult,
            onPressed: _computePointToPoint,
          ),
          const SizedBox(height: 8),
          _buildComputeRow(
            label: 'P2 to Line P1/V1',
            result: _pointToLineResult,
            onPressed: _computePointToLine,
          ),
          const SizedBox(height: 8),
          _buildComputeRow(
            label: 'P2 to Plane P1/V1',
            result: _pointToPlaneResult,
            onPressed: _computePointToPlane,
          ),
          const SizedBox(height: 8),
          _buildComputeRow(
            label: 'Line P1/V1 to Line P2/V2',
            result: _lineToLineResult,
            onPressed: _computeLineToLine,
          ),
        ],
      ),
    ),
  );

  Widget _buildComputeRow({
    required String label,
    required String? result,
    required VoidCallback onPressed,
  }) => Row(
    children: [
      ElevatedButton(onPressed: onPressed, child: Text(label)),
      const SizedBox(width: 12),
      Container(
        constraints: const BoxConstraints(
          minWidth: DistanceDemo._resultMinWidth,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey),
          borderRadius: BorderRadius.circular(DistanceDemo._resultBorderRadius),
        ),
        child: Text(
          result ?? '',
          style: const TextStyle(fontSize: DistanceDemo._resultFontSize),
        ),
      ),
    ],
  );

  // ---------------------------------------------------------------------------
  // Computation callbacks
  // ---------------------------------------------------------------------------

  void _computePointToPoint() {
    final p1 = _parsePoint(_p1xCtrl, _p1yCtrl, _p1zCtrl);
    final p2 = _parsePoint(_p2xCtrl, _p2yCtrl, _p2zCtrl);
    if (p1 == null || p2 == null) return _showParseError();

    final d = distancePointToPoint(
      p1.x, p1.y, p1.z,
      p2.x, p2.y, p2.z,
    );
    setState(() {
      _pointToPointResult = d.toStringAsFixed(
        DistanceDemo._resultFractionDigits,
      );
    });
  }

  void _computePointToLine() {
    final p1 = _parsePoint(_p1xCtrl, _p1yCtrl, _p1zCtrl);
    final p2 = _parsePoint(_p2xCtrl, _p2yCtrl, _p2zCtrl);
    final v1 = _parsePoint(_v1xCtrl, _v1yCtrl, _v1zCtrl);
    if (p1 == null || p2 == null || v1 == null) return _showParseError();

    try {
      final d = distancePointToLine(
        p2.x, p2.y, p2.z,
        p1.x, p1.y, p1.z,
        v1.x, v1.y, v1.z,
      );
      setState(() {
        _pointToLineResult = d.toStringAsFixed(
          DistanceDemo._resultFractionDigits,
        );
      });
    } on ArgumentError catch (e) {
      _showError(e.message.toString());
    }
  }

  void _computePointToPlane() {
    final p1 = _parsePoint(_p1xCtrl, _p1yCtrl, _p1zCtrl);
    final p2 = _parsePoint(_p2xCtrl, _p2yCtrl, _p2zCtrl);
    final v1 = _parsePoint(_v1xCtrl, _v1yCtrl, _v1zCtrl);
    if (p1 == null || p2 == null || v1 == null) return _showParseError();

    try {
      final d = distancePointToPlane(
        p2.x, p2.y, p2.z,
        p1.x, p1.y, p1.z,
        v1.x, v1.y, v1.z,
      );
      setState(() {
        _pointToPlaneResult = d.toStringAsFixed(
          DistanceDemo._resultFractionDigits,
        );
      });
    } on ArgumentError catch (e) {
      _showError(e.message.toString());
    }
  }

  void _computeLineToLine() {
    final p1 = _parsePoint(_p1xCtrl, _p1yCtrl, _p1zCtrl);
    final p2 = _parsePoint(_p2xCtrl, _p2yCtrl, _p2zCtrl);
    final v1 = _parsePoint(_v1xCtrl, _v1yCtrl, _v1zCtrl);
    final v2 = _parsePoint(_v2xCtrl, _v2yCtrl, _v2zCtrl);
    if (p1 == null || p2 == null || v1 == null || v2 == null) {
      return _showParseError();
    }

    try {
      final d = distanceLineToLine(
        p1.x, p1.y, p1.z,
        p2.x, p2.y, p2.z,
        v1.x, v1.y, v1.z,
        v2.x, v2.y, v2.z,
      );
      setState(() {
        _lineToLineResult = d.toStringAsFixed(
          DistanceDemo._resultFractionDigits,
        );
      });
    } on ArgumentError catch (e) {
      _showError(e.message.toString());
    }
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  ({double x, double y, double z})? _parsePoint(
    TextEditingController xCtrl,
    TextEditingController yCtrl,
    TextEditingController zCtrl,
  ) {
    final x = double.tryParse(xCtrl.text);
    final y = double.tryParse(yCtrl.text);
    final z = double.tryParse(zCtrl.text);
    if (x == null || y == null || z == null) return null;
    return (x: x, y: y, z: z);
  }

  void _showParseError() => _showError('Please enter valid numbers.');

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}
