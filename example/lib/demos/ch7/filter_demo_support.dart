import 'dart:ui' as ui;

import '../../utils.dart';
import 'filter_entries.dart';

enum FilterDemoSourceKind { defaultSource, rank, morphology }

FilterDemoSourceKind filterDemoSourceKindForEntry(
  FilterEntry entry, {
  required FilterDemoSourceKind customSourceKind,
}) {
  if (entry.isCustom) return customSourceKind;
  if (entry.rank != null) return FilterDemoSourceKind.rank;
  if (entry.label == 'Erosion' || entry.label == 'Dilation') {
    return FilterDemoSourceKind.morphology;
  }
  return FilterDemoSourceKind.defaultSource;
}

String filterDemoSourceKindLabel(FilterDemoSourceKind sourceKind) =>
    switch (sourceKind) {
      FilterDemoSourceKind.defaultSource => 'Shapes',
      FilterDemoSourceKind.rank => 'Rank',
      FilterDemoSourceKind.morphology => 'Morphology',
    };

bool shouldShowKernelDisplay(FilterEntry entry) => entry.rank == null;

Future<ui.Image> generateFilterDemoSourceImage(
  FilterDemoSourceKind sourceKind, {
  required double size,
}) => switch (sourceKind) {
  FilterDemoSourceKind.rank => generateRankFilterSourceImage(size: size),
  FilterDemoSourceKind.morphology => generateMorphologySourceImage(size: size),
  FilterDemoSourceKind.defaultSource => generateRandomShapesImage(size: size),
};
