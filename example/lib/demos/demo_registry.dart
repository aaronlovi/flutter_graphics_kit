import 'package:flutter/material.dart';

import 'ch1/bar_chart_demo.dart';
import 'ch1/ellipses_demo.dart';
import 'ch1/fills_demo.dart';
import 'ch1/font_preview_demo.dart';
import 'ch1/mirror_demo.dart';
import 'ch1/paint_picture_demo.dart';
import 'ch1/pie_slice_demo.dart';
import 'ch1/rubber_box_demo.dart';
import 'ch1/style_box_demo.dart';

class Demo {
  final String title;
  final WidgetBuilder builder;

  const Demo({required this.title, required this.builder});
}

class DemoChapter {
  final String title;
  final List<Demo> demos;

  const DemoChapter({required this.title, required this.demos});
}

final List<DemoChapter> chapters = [
  DemoChapter(
    title: 'Chapter 1: Visual Basics',
    demos: [
      Demo(
        title: 'Bar Chart',
        builder: (_) => const BarChartDemo(),
      ),
      Demo(
        title: 'Font Preview',
        builder: (_) => const FontPreviewDemo(),
      ),
      Demo(
        title: 'Fills',
        builder: (_) => const FillsDemo(),
      ),
      Demo(
        title: 'Ellipses',
        builder: (_) => const EllipsesDemo(),
      ),
      Demo(
        title: 'Mirror',
        builder: (_) => const MirrorDemo(),
      ),
      Demo(
        title: 'PaintPicture',
        builder: (_) => const PaintPictureDemo(),
      ),
      Demo(
        title: 'Rubber Box',
        builder: (_) => const RubberBoxDemo(),
      ),
      Demo(
        title: 'Pie Slice',
        builder: (_) => const PieSliceDemo(),
      ),
      Demo(
        title: 'Style Box',
        builder: (_) => const StyleBoxDemo(),
      ),
    ],
  ),
];
