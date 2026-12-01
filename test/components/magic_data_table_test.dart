import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

Widget _wrap(Widget child, {double width = 320}) {
  return MediaQuery(
    data: MediaQueryData(size: Size(width, 800)),
    child: MaterialApp(
      theme: MagicThemeFactory.createTheme(
        preset: MagicPreset.modern,
        brightness: Brightness.light,
      ),
      builder: MagicAdaptive.builder(),
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  group('MagicDataTable', () {
    testWidgets('long column labels at 320dp do not overflow', (tester) async {
      await tester.pumpWidget(
        _wrap(
          SingleChildScrollView(
            child: MagicDataTable<Map<String, String>>(
              columns: <MagicTableColumn<Map<String, String>>>[
                MagicTableColumn<Map<String, String>>(
                  label:
                      'Very Long Column Header Label That Exceeds Narrow Mobile Widths',
                  cellBuilder: (r) => Text(r['val']!),
                ),
              ],
              rows: const <Map<String, String>>[
                <String, String>{'val': '12,345.67'},
              ],
            ),
          ),
          width: 320,
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('12,345.67'), findsOneWidget);
    });

    testWidgets('lazyMobile with 1000 rows and bounded height builds lazily', (
      tester,
    ) async {
      var builtCount = 0;
      final rows = List<int>.generate(1000, (i) => i);

      await tester.pumpWidget(
        _wrap(
          SizedBox(
            height: 600,
            child: MagicDataTable<int>(
              lazyMobile: true,
              columns: <MagicTableColumn<int>>[
                MagicTableColumn<int>(
                  label: 'Row',
                  cellBuilder: (r) {
                    builtCount++;
                    return Text('Item $r');
                  },
                ),
              ],
              rows: rows,
            ),
          ),
          width: 390,
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.byType(ListView), findsOneWidget);
      expect(builtCount, lessThan(40));
    });

    testWidgets(
      'inside a parent SingleChildScrollView, default eager mode works while unbounded lazyMobile throws',
      (tester) async {
        final rows = List<int>.generate(10, (i) => i);

        // Default (lazyMobile: false) works inside SingleChildScrollView.
        await tester.pumpWidget(
          _wrap(
            SingleChildScrollView(
              child: MagicDataTable<int>(
                columns: <MagicTableColumn<int>>[
                  MagicTableColumn<int>(
                    label: 'Row',
                    cellBuilder: (r) => Text('Item $r'),
                  ),
                ],
                rows: rows,
              ),
            ),
            width: 390,
          ),
        );
        expect(tester.takeException(), isNull);

        // lazyMobile: true inside unbounded SingleChildScrollView throws viewport error.
        await tester.pumpWidget(
          _wrap(
            SingleChildScrollView(
              child: MagicDataTable<int>(
                lazyMobile: true,
                columns: <MagicTableColumn<int>>[
                  MagicTableColumn<int>(
                    label: 'Row',
                    cellBuilder: (r) => Text('Item $r'),
                  ),
                ],
                rows: rows,
              ),
            ),
            width: 390,
          ),
        );
        expect(tester.takeException(), isNotNull);
      },
    );
  });
}
