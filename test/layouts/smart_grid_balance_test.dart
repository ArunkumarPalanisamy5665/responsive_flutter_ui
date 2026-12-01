import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

void main() {
  group('balancedColumnCount', () {
    test('four items in a three-column space become two columns', () {
      expect(SmartGrid.balancedColumnCount(columns: 3, itemCount: 4), 2);
    });

    test('four items keep four columns when four fit', () {
      expect(SmartGrid.balancedColumnCount(columns: 4, itemCount: 4), 4);
    });

    test('an even division is left alone', () {
      expect(SmartGrid.balancedColumnCount(columns: 3, itemCount: 6), 3);
      expect(SmartGrid.balancedColumnCount(columns: 2, itemCount: 8), 2);
    });

    test('a count with no near divisor is not collapsed', () {
      // 7 items would only divide at 1 column. 3 + 3 + 1 beats a single file.
      expect(SmartGrid.balancedColumnCount(columns: 3, itemCount: 7), 3);
      expect(SmartGrid.balancedColumnCount(columns: 5, itemCount: 11), 5);
    });

    test('fewer items than columns never pads the row', () {
      expect(SmartGrid.balancedColumnCount(columns: 4, itemCount: 2), 2);
      expect(SmartGrid.balancedColumnCount(columns: 4, itemCount: 1), 1);
    });

    test('a single column is already balanced', () {
      expect(SmartGrid.balancedColumnCount(columns: 1, itemCount: 5), 1);
    });
  });

  testWidgets('balanceRows lays four cards out 2x2 where 3 would fit',
      (tester) async {
    // The surface must actually be wide enough for three 280px columns
    // (3 * 280 + 2 * 16 = 872), otherwise both cases collapse to two and the
    // test proves nothing.
    tester.view.physicalSize = const Size(1000, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    Future<Size> sizeOf(bool balance) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 1000,
            child: SmartGrid(
              minItemWidth: 280,
              spacing: 16,
              balanceRows: balance,
              sizing: SmartGridSizing.intrinsic,
              shrinkWrap: true,
              children: List<Widget>.generate(
                4,
                (i) => SizedBox(height: 100, child: Text('card $i')),
              ),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      return tester.getSize(find.text('card 0').first);
    }

    final unbalanced = await sizeOf(false);
    final balanced = await sizeOf(true);

    // Three columns of 1000px give ~322 each; two give ~492.
    expect(unbalanced.width, lessThan(380));
    expect(balanced.width, greaterThan(450));
    expect(balanced.width, greaterThan(unbalanced.width),
        reason: 'two columns should give each card more width than three');
  });
}
