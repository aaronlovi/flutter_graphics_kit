import 'package:flutter/material.dart';

import 'demos/demo_registry.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Graphics Kit Example',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      debugShowCheckedModeBanner: false,
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const _desktopBreakpoint = 900.0;
  static const _chapterPaneWidth = 240.0;
  static const _gridBreakpointMedium = 700.0;
  static const _gridBreakpointLarge = 1100.0;

  int _selectedChapterIndex = _firstNonEmptyChapterIndex;

  static int get _firstNonEmptyChapterIndex {
    final index = chapters.indexWhere((chapter) => chapter.demos.isNotEmpty);
    return index >= 0 ? index : 0;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= _desktopBreakpoint;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Graphics Kit Example'),
            backgroundColor: Theme.of(context).colorScheme.inversePrimary,
          ),
          body: isDesktop ? _buildDesktopLayout() : _buildCompactLayout(),
        );
      },
    );
  }

  Widget _buildDesktopLayout() => Row(
    children: [
      SizedBox(width: _chapterPaneWidth, child: _buildChapterPane()),
      const VerticalDivider(width: 1),
      Expanded(child: _buildDemoPane()),
    ],
  );

  Widget _buildCompactLayout() => Column(
    children: [
      _buildCompactChapterSelector(),
      const Divider(height: 1),
      Expanded(child: _buildDemoPane()),
    ],
  );

  Widget _buildChapterPane() => ListView.builder(
    itemCount: chapters.length,
    itemBuilder: (context, index) {
      final chapter = chapters[index];
      final isEmpty = chapter.demos.isEmpty;
      final isSelected = index == _selectedChapterIndex;

      return ListTile(
        dense: true,
        visualDensity: VisualDensity.compact,
        title: Text(
          chapter.title,
          style: TextStyle(
            fontSize: 14,
            color: isEmpty ? Colors.grey.shade400 : null,
            fontStyle: isEmpty ? FontStyle.italic : null,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
        selected: isSelected,
        enabled: !isEmpty,
        onTap: isEmpty
            ? null
            : () => setState(() => _selectedChapterIndex = index),
      );
    },
  );

  Widget _buildCompactChapterSelector() => Padding(
    padding: const EdgeInsets.all(12),
    child: DropdownButtonFormField<int>(
      initialValue: _selectedChapterIndex,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Chapter',
        border: OutlineInputBorder(),
        isDense: true,
      ),
      items: [
        for (var i = 0; i < chapters.length; i++)
          DropdownMenuItem<int>(
            value: i,
            enabled: chapters[i].demos.isNotEmpty,
            child: Text(chapters[i].title),
          ),
      ],
      onChanged: (value) {
        if (value != null && chapters[value].demos.isNotEmpty) {
          setState(() => _selectedChapterIndex = value);
        }
      },
    ),
  );

  Widget _buildDemoPane() {
    final chapter = chapters[_selectedChapterIndex];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = _gridColumnCount(constraints.maxWidth);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
              child: Text(
                chapter.title,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            Expanded(
              child: chapter.demos.isEmpty
                  ? _buildEmptyChapterState()
                  : GridView.builder(
                      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        crossAxisSpacing: 4,
                        mainAxisSpacing: 4,
                        childAspectRatio: _itemAspectRatio(columns),
                      ),
                      itemCount: chapter.demos.length,
                      itemBuilder: (context, index) {
                        return _DemoListItem(demo: chapter.demos[index]);
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildEmptyChapterState() => Center(
    child: Text(
      'No demos available for this chapter.',
      style: TextStyle(color: Colors.grey.shade600),
    ),
  );

  int _gridColumnCount(double width) {
    if (width >= _gridBreakpointLarge) return 3;
    if (width >= _gridBreakpointMedium) return 2;
    return 1;
  }

  double _itemAspectRatio(int columns) {
    switch (columns) {
      case 3:
        return 8.5;
      case 2:
        return 8.0;
      default:
        return 9.5;
    }
  }
}

class _DemoListItem extends StatelessWidget {
  final Demo demo;

  const _DemoListItem({required this.demo});

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(6),
    onTap: () {
      Navigator.of(context).push(MaterialPageRoute(builder: demo.builder));
    },
    child: Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    demo.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      height: 1.0,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    demo.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      height: 1.0,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.chevron_right,
              size: 14,
              color: Theme.of(context).colorScheme.primary,
            ),
          ],
        ),
      ),
    ),
  );
}
