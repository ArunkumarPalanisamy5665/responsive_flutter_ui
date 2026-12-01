import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

class _StatefulProbe extends StatefulWidget {
  const _StatefulProbe();

  @override
  State<_StatefulProbe> createState() => _StatefulProbeState();
}

class _StatefulProbeState extends State<_StatefulProbe> {
  int count = 0;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: () => setState(() => count++),
      child: Text('count:$count'),
    );
  }
}

Widget _wrapAtWidth(double width, Widget child) {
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
  testWidgets(
    'AdaptiveCard without onTap preserves child State when resizing across desktop breakpoint',
    (tester) async {
      const card = AdaptiveCard(child: _StatefulProbe());

      // Start at mobile/tablet (< 1024).
      await tester.pumpWidget(_wrapAtWidth(800, card));
      await tester.tap(find.text('count:0'));
      await tester.pump();
      expect(find.text('count:1'), findsOneWidget);

      // Resize to desktop (>= 1024).
      await tester.pumpWidget(_wrapAtWidth(1200, card));
      await tester.pump();
      expect(find.text('count:1'), findsOneWidget);

      // Resize back below desktop (< 1024).
      await tester.pumpWidget(_wrapAtWidth(800, card));
      await tester.pump();
      expect(find.text('count:1'), findsOneWidget);
    },
  );
}
