import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

void main() {
  group('SmartGrid column calculation tests', () {
    test('calculates single column on small screens', () {
      final columns = SmartGrid.calculateColumnCount(
        availableWidth: 360,
        minItemWidth: 260,
        spacing: 16,
      );
      expect(columns, 1);
    });

    test('calculates multiple columns on wide screens', () {
      final columns = SmartGrid.calculateColumnCount(
        availableWidth: 850,
        minItemWidth: 260,
        spacing: 16,
      );
      // (850 + 16) / (260 + 16) = 866 / 276 = 3.13 -> 3 columns
      expect(columns, 3);
    });

    test('respects maxColumns cap', () {
      final columns = SmartGrid.calculateColumnCount(
        availableWidth: 1920,
        minItemWidth: 200,
        spacing: 16,
        maxColumns: 4,
      );
      expect(columns, 4);
    });
  });
}
