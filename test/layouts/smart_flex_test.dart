import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

void main() {
  testWidgets(
      'SmartFlex collapses to Column when width is constrained below threshold',
      (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox(
            width: 300,
            child: SmartFlex(
              collapseBreakpoint: 500,
              children: [
                Text('First'),
                Text('Second'),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.byType(Column), findsOneWidget);
    expect(find.byType(Row), findsNothing);
  });

  testWidgets('SmartFlex renders as Row when width is above threshold',
      (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox(
            width: 600,
            child: SmartFlex(
              collapseBreakpoint: 500,
              children: [
                Text('First'),
                Text('Second'),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.byType(Row), findsOneWidget);
    expect(find.byType(Column), findsNothing);
  });
}
