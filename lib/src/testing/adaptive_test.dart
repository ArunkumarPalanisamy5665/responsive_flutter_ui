import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meta/meta.dart';

/// One viewport in a responsive sweep.
@immutable
class AdaptiveViewport {
  const AdaptiveViewport(
    this.name,
    this.size, {
    this.textScale = 1.0,
  });

  final String name;
  final Size size;
  final double textScale;

  Orientation get orientation =>
      size.width >= size.height ? Orientation.landscape : Orientation.portrait;

  /// The same viewport rotated.
  AdaptiveViewport get rotated => AdaptiveViewport(
        '$name ${orientation == Orientation.portrait ? 'landscape' : 'portrait'}',
        Size(size.height, size.width),
        textScale: textScale,
      );

  /// The same viewport with the reader's text size turned up.
  AdaptiveViewport withTextScale(double scale) =>
      AdaptiveViewport('$name @${scale}x text', size, textScale: scale);

  @override
  String toString() => '$name (${size.width.toInt()}x${size.height.toInt()}'
      '${textScale == 1.0 ? '' : ', text ${textScale}x'})';
}

/// Ready-made viewports, so a test does not have to invent device sizes.
abstract final class AdaptiveViewports {
  static const AdaptiveViewport smallPhone =
      AdaptiveViewport('small phone', Size(320, 568));
  static const AdaptiveViewport phone =
      AdaptiveViewport('phone', Size(390, 844));
  static const AdaptiveViewport largePhone =
      AdaptiveViewport('large phone', Size(430, 932));
  static const AdaptiveViewport tablet =
      AdaptiveViewport('tablet', Size(834, 1112));
  static const AdaptiveViewport desktop =
      AdaptiveViewport('desktop', Size(1440, 900));
  static const AdaptiveViewport desktopLarge =
      AdaptiveViewport('large desktop', Size(1920, 1080));

  /// A phone, a tablet and a desktop: the cheapest useful sweep.
  static const List<AdaptiveViewport> core = <AdaptiveViewport>[
    phone,
    tablet,
    desktop,
  ];

  /// Every size the package commits to supporting.
  static const List<AdaptiveViewport> all = <AdaptiveViewport>[
    smallPhone,
    phone,
    largePhone,
    tablet,
    desktop,
    desktopLarge,
  ];

  static const List<AdaptiveViewport> phones = <AdaptiveViewport>[
    smallPhone,
    phone,
    largePhone,
  ];
}

/// What one render at one viewport produced.
@immutable
class AdaptiveRenderReport {
  const AdaptiveRenderReport({
    required this.viewport,
    required this.overflows,
    required this.errors,
    required this.horizontalScroll,
  });

  final AdaptiveViewport viewport;

  /// One entry per overflowing box. Empty is the contract.
  final List<String> overflows;

  /// Layout assertions and anything else the framework reported.
  final List<String> errors;

  /// True when something scrolls sideways, which a page layout should not.
  final bool horizontalScroll;

  bool get clean => overflows.isEmpty && errors.isEmpty && !horizontalScroll;

  String describe() {
    if (clean) return '$viewport: ok';
    final parts = <String>[
      if (overflows.isNotEmpty) '${overflows.length} overflow',
      if (errors.isNotEmpty) '${errors.length} error',
      if (horizontalScroll) 'scrolls horizontally',
    ];
    final detail =
        <String>[...overflows, ...errors].take(4).map((e) => '\n    $e').join();
    return '$viewport: ${parts.join(', ')}$detail';
  }
}

/// Renders [build] at [viewport] and collects every layout complaint.
///
/// `tester.takeException()` surfaces only the first failure, which is no use
/// for a responsive sweep: a screen that overflows in four places would look
/// like a screen with one problem. A collector on `FlutterError.onError`
/// catches all of them and keeps overflow -- the thing the responsive
/// contract is about -- separate from other exceptions.
Future<AdaptiveRenderReport> renderAtViewport(
  WidgetTester tester,
  AdaptiveViewport viewport,
  Widget Function() build, {
  Future<void> Function(WidgetTester tester)? after,
}) async {
  final overflows = <String>[];
  final errors = <String>[];

  void record(String raw) {
    final line = raw.split('\n').first;
    if (raw.contains('overflowed by')) {
      overflows.add(line);
    } else {
      errors.add(line);
    }
  }

  final previous = FlutterError.onError;
  FlutterError.onError =
      (FlutterErrorDetails details) => record(details.exceptionAsString());

  tester.view.physicalSize = viewport.size;
  tester.view.devicePixelRatio = 1.0;

  try {
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(
          size: viewport.size,
          textScaler: TextScaler.linear(viewport.textScale),
        ),
        child: build(),
      ),
    );
    await tester.pumpAndSettle();
    if (after != null) await after(tester);
  } catch (e) {
    record(e.toString());
  } finally {
    FlutterError.onError = previous;
  }

  final pending = tester.takeException();
  if (pending != null) record(pending.toString());

  // A single-line text field scrolls horizontally on purpose: EditableText
  // is how the caret stays visible past the right edge. Counting that as a
  // layout fault would make every screen with a TextField look broken, so
  // only scrollables outside an EditableText count.
  var sideways = false;
  for (final element in find.byType(Scrollable).evaluate()) {
    final scrollable = element.widget as Scrollable;
    if (scrollable.axisDirection != AxisDirection.left &&
        scrollable.axisDirection != AxisDirection.right) {
      continue;
    }
    var insideEditable = false;
    element.visitAncestorElements((ancestor) {
      if (ancestor.widget is EditableText) {
        insideEditable = true;
        return false;
      }
      return true;
    });
    if (!insideEditable) {
      sideways = true;
      break;
    }
  }

  // Leaving the view resized would leak into the next test in the file.
  tester.view.resetPhysicalSize();
  tester.view.resetDevicePixelRatio();

  return AdaptiveRenderReport(
    viewport: viewport,
    overflows: overflows,
    errors: errors,
    horizontalScroll: sideways,
  );
}

/// Declares one `testWidgets` per viewport for [build].
///
/// One test per viewport rather than one test looping over them, so a
/// failure names the size it happened at and the others still run:
///
/// ```dart
/// testAdaptiveWidgets(
///   'the dashboard',
///   (tester, viewport) => const DashboardScreen(),
///   viewports: AdaptiveViewports.all,
///   textScales: const <double>[1.0, 1.5],
///   includeRotated: true,
/// );
/// ```
///
/// By default a viewport passes when nothing overflowed, nothing threw and
/// nothing scrolls sideways. [verify] adds assertions of your own, and
/// receives the viewport so it can expect a rail on desktop and a bottom bar
/// on a phone.
@isTestGroup
void testAdaptiveWidgets(
  String description,
  Widget Function(WidgetTester tester, AdaptiveViewport viewport) build, {
  List<AdaptiveViewport> viewports = AdaptiveViewports.core,
  List<double> textScales = const <double>[1.0],
  bool includeRotated = false,
  bool expectNoOverflow = true,
  bool expectNoHorizontalScroll = true,
  Future<void> Function(WidgetTester tester, AdaptiveViewport viewport)? verify,
  Future<void> Function(WidgetTester tester, AdaptiveViewport viewport)?
      interact,
  bool skip = false,
  Timeout? timeout,
}) {
  final matrix = <AdaptiveViewport>[
    for (final vp in viewports)
      for (final scale in textScales) ...<AdaptiveViewport>[
        scale == 1.0 ? vp : vp.withTextScale(scale),
        if (includeRotated)
          scale == 1.0 ? vp.rotated : vp.rotated.withTextScale(scale),
      ],
  ];

  group(description, () {
    for (final viewport in matrix) {
      testWidgets(viewport.toString(), (tester) async {
        final report = await renderAtViewport(
          tester,
          viewport,
          () => build(tester, viewport),
          after: interact == null ? null : (t) async => interact(t, viewport),
        );

        if (expectNoOverflow) {
          expect(
            report.overflows,
            isEmpty,
            reason: 'overflowed at $viewport:\n${report.describe()}',
          );
        }
        expect(
          report.errors,
          isEmpty,
          reason: 'threw at $viewport:\n${report.describe()}',
        );
        if (expectNoHorizontalScroll) {
          expect(
            report.horizontalScroll,
            isFalse,
            reason: 'scrolls horizontally at $viewport',
          );
        }
        if (verify != null) await verify(tester, viewport);
      }, skip: skip, timeout: timeout);
    }
  });
}

/// Sweeps [build] across [viewports] inside a single test and returns every
/// report, for when you want to inspect or print the whole matrix rather
/// than fail on the first bad size.
Future<List<AdaptiveRenderReport>> sweepViewports(
  WidgetTester tester,
  Widget Function(AdaptiveViewport viewport) build, {
  List<AdaptiveViewport> viewports = AdaptiveViewports.all,
}) async {
  final out = <AdaptiveRenderReport>[];
  for (final vp in viewports) {
    out.add(await renderAtViewport(tester, vp, () => build(vp)));
  }
  return out;
}

/// Fails with every bad viewport listed, not just the first.
void expectAllViewportsClean(List<AdaptiveRenderReport> reports) {
  final bad = reports.where((r) => !r.clean).toList();
  if (bad.isEmpty) return;
  fail(
    '${bad.length} of ${reports.length} viewports had problems:\n'
    '${bad.map((r) => '  ${r.describe()}').join('\n')}',
  );
}
