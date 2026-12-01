// A smoke test for the showcase app.
//
// This file started life as the default Flutter counter template, which
// referred to a `MyApp` this project does not have and did not compile. It
// now boots the real app instead.

import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui_example/main.dart';

void main() {
  testWidgets('the showcase app boots without throwing', (tester) async {
    await tester.pumpWidget(const ShowcaseApp());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
