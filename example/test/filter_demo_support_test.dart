import 'package:example/demos/ch7/filter_demo_support.dart';
import 'package:example/demos/ch7/filter_entries.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('filterDemoSourceKindForEntry', () {
    final customEntry = filterEntries.firstWhere((entry) => entry.isCustom);
    final rankEntries = filterEntries.where((entry) => entry.rank != null);
    final morphologyEntries = filterEntries.where(
      (entry) => entry.label == 'Erosion' || entry.label == 'Dilation',
    );
    final defaultEntries = filterEntries.where(
      (entry) =>
          !entry.isHeader &&
          !entry.isCustom &&
          entry.rank == null &&
          entry.label != 'Erosion' &&
          entry.label != 'Dilation',
    );

    final cases = [
      (
        description: 'default kernel filters use the default source',
        entry: filterEntries.firstWhere((entry) => entry.label == 'Identity'),
        customSourceKind: FilterDemoSourceKind.morphology,
        expected: FilterDemoSourceKind.defaultSource,
      ),
      (
        description: 'rank filters use the rank source',
        entry: filterEntries.firstWhere((entry) => entry.rank == 5),
        customSourceKind: FilterDemoSourceKind.defaultSource,
        expected: FilterDemoSourceKind.rank,
      ),
      (
        description: 'erosion uses the morphology source',
        entry: filterEntries.firstWhere((entry) => entry.label == 'Erosion'),
        customSourceKind: FilterDemoSourceKind.defaultSource,
        expected: FilterDemoSourceKind.morphology,
      ),
      (
        description: 'dilation uses the morphology source',
        entry: filterEntries.firstWhere((entry) => entry.label == 'Dilation'),
        customSourceKind: FilterDemoSourceKind.defaultSource,
        expected: FilterDemoSourceKind.morphology,
      ),
      (
        description: 'custom filters honor the selected custom source',
        entry: customEntry,
        customSourceKind: FilterDemoSourceKind.rank,
        expected: FilterDemoSourceKind.rank,
      ),
      (
        description: 'custom filters can use the morphology source',
        entry: customEntry,
        customSourceKind: FilterDemoSourceKind.morphology,
        expected: FilterDemoSourceKind.morphology,
      ),
    ];

    for (final testCase in cases) {
      test(testCase.description, () {
        expect(
          filterDemoSourceKindForEntry(
            testCase.entry,
            customSourceKind: testCase.customSourceKind,
          ),
          testCase.expected,
        );
      });
    }

    test('all rank filters use the rank source', () {
      for (final entry in rankEntries) {
        expect(
          filterDemoSourceKindForEntry(
            entry,
            customSourceKind: FilterDemoSourceKind.defaultSource,
          ),
          FilterDemoSourceKind.rank,
          reason: entry.label,
        );
      }
    });

    test('all morphology filters use the morphology source', () {
      for (final entry in morphologyEntries) {
        expect(
          filterDemoSourceKindForEntry(
            entry,
            customSourceKind: FilterDemoSourceKind.defaultSource,
          ),
          FilterDemoSourceKind.morphology,
          reason: entry.label,
        );
      }
    });

    test('all other concrete filters use the default source', () {
      for (final entry in defaultEntries) {
        expect(
          filterDemoSourceKindForEntry(
            entry,
            customSourceKind: FilterDemoSourceKind.rank,
          ),
          FilterDemoSourceKind.defaultSource,
          reason: entry.label,
        );
      }
    });
  });

  group('filterDemoSourceKindLabel', () {
    final cases = [
      (kind: FilterDemoSourceKind.defaultSource, label: 'Shapes'),
      (kind: FilterDemoSourceKind.rank, label: 'Rank'),
      (kind: FilterDemoSourceKind.morphology, label: 'Morphology'),
    ];

    for (final testCase in cases) {
      test('${testCase.kind} maps to ${testCase.label}', () {
        expect(filterDemoSourceKindLabel(testCase.kind), testCase.label);
      });
    }
  });

  group('shouldShowKernelDisplay', () {
    final cases = [
      (
        description: 'kernel filters show the kernel display',
        entry: filterEntries.firstWhere((entry) => entry.label == 'Identity'),
        expected: true,
      ),
      (
        description: 'rank filters hide the kernel display',
        entry: filterEntries.firstWhere((entry) => entry.rank == 1),
        expected: false,
      ),
      (
        description: 'custom filters show the kernel display',
        entry: filterEntries.firstWhere((entry) => entry.isCustom),
        expected: true,
      ),
      (
        description: 'morphology filters show the kernel display',
        entry: filterEntries.firstWhere((entry) => entry.label == 'Erosion'),
        expected: true,
      ),
    ];

    for (final testCase in cases) {
      test(testCase.description, () {
        expect(shouldShowKernelDisplay(testCase.entry), testCase.expected);
      });
    }

    test('all rank filters hide the kernel display', () {
      for (final entry in filterEntries.where((entry) => entry.rank != null)) {
        expect(shouldShowKernelDisplay(entry), isFalse, reason: entry.label);
      }
    });

    test('all non-rank concrete filters show the kernel display', () {
      for (final entry in filterEntries.where(
        (entry) => !entry.isHeader && entry.rank == null,
      )) {
        expect(shouldShowKernelDisplay(entry), isTrue, reason: entry.label);
      }
    });
  });
}
