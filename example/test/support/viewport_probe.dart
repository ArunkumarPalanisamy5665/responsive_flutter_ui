import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// One viewport from the responsive matrix.
@immutable
class Viewport {
  const Viewport(this.name, this.size, {this.textScale = 1.0});

  final String name;
  final Size size;
  final double textScale;

  Viewport get landscape => Viewport(
        '$name landscape',
        Size(size.height, size.width),
        textScale: textScale,
      );

  Viewport scaled(double s) =>
      Viewport('$name @${s}x text', size, textScale: s);

  @override
  String toString() => '$name ${size.width.toInt()}x${size.height.toInt()}'
      '${textScale == 1.0 ? '' : ' @${textScale}x'}';
}

/// The sizes the project commits to supporting.
const List<Viewport> kViewportMatrix = <Viewport>[
  Viewport('small phone', Size(320, 568)),
  Viewport('phone', Size(375, 812)),
  Viewport('large phone', Size(430, 932)),
  Viewport('tablet portrait', Size(768, 1024)),
  Viewport('tablet landscape', Size(1024, 768)),
  Viewport('desktop', Size(1440, 900)),
  Viewport('desktop large', Size(1920, 1080)),
];

/// What a single render at one viewport produced.
@immutable
class ProbeResult {
  const ProbeResult(this.viewport, this.overflows, this.otherErrors);

  final Viewport viewport;

  /// Pixels of RenderFlex overflow, one entry per overflowing box.
  final List<String> overflows;

  /// Exceptions that are not overflow (assertion failures, layout errors).
  final List<String> otherErrors;

  bool get clean => overflows.isEmpty && otherErrors.isEmpty;

  @override
  String toString() {
    if (clean) return '$viewport  OK';
    final parts = <String>[
      if (overflows.isNotEmpty) '${overflows.length} overflow',
      if (otherErrors.isNotEmpty) '${otherErrors.length} error',
    ];
    return '$viewport  ${parts.join(', ')}';
  }
}

/// Renders [build] at [vp] and reports every layout complaint it provokes.
///
/// `tester.takeException()` surfaces only the first failure, which is no use
/// for a responsive sweep: a screen that overflows in four places at 320px
/// would look like a screen with one problem. Installing a collector on
/// `FlutterError.onError` captures all of them, and separates overflow -- the
/// thing the responsive contract is actually about -- from other exceptions.
Future<ProbeResult> probeViewport(
  WidgetTester tester,
  Viewport vp,
  Widget Function() build,
) async {
  final overflows = <String>[];
  final others = <String>[];

  final previous = FlutterError.onError;
  FlutterError.onError = (FlutterErrorDetails details) {
    final text = details.exceptionAsString();
    if (text.contains('overflowed by')) {
      overflows.add(text.split('\n').first);
    } else {
      others.add(text.split('\n').first);
    }
  };

  tester.view.physicalSize = vp.size;
  tester.view.devicePixelRatio = 1.0;

  try {
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(
          size: vp.size,
          textScaler: TextScaler.linear(vp.textScale),
        ),
        child: build(),
      ),
    );
    await tester.pumpAndSettle();
  } catch (e) {
    others.add(e.toString().split('\n').first);
  } finally {
    FlutterError.onError = previous;
  }

  // Anything still queued on the tester counts too.
  final pending = tester.takeException();
  if (pending != null) {
    final text = pending.toString().split('\n').first;
    if (text.contains('overflowed by')) {
      overflows.add(text);
    } else {
      others.add(text);
    }
  }

  tester.view.resetPhysicalSize();
  tester.view.resetDevicePixelRatio();
  return ProbeResult(vp, overflows, others);
}

/// True when the tree scrolls horizontally, which no page layout should.
bool hasHorizontalScroll(WidgetTester tester) {
  for (final s in tester.widgetList<Scrollable>(find.byType(Scrollable))) {
    if (s.axisDirection == AxisDirection.left ||
        s.axisDirection == AxisDirection.right) {
      return true;
    }
  }
  return false;
}

/// Prints a sweep as a table and returns the failing results.
List<ProbeResult> reportSweep(String label, List<ProbeResult> results) {
  final bad = results.where((r) => !r.clean).toList();
  // ignore: avoid_print
  print('--- $label: ${results.length - bad.length}/${results.length} clean');
  for (final r in results) {
    // ignore: avoid_print
    print('    $r');
    for (final o in r.overflows) {
      // ignore: avoid_print
      print('        $o');
    }
    for (final o in r.otherErrors) {
      // ignore: avoid_print
      print('        $o');
    }
  }
  return bad;
}
