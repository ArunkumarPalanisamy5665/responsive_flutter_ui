/// Testing helpers for responsive Flutter UIs.
///
/// A separate entry point on purpose: it imports `flutter_test`, which
/// belongs in a test binary and not in an app.
///
/// ```dart
/// import 'package:magic_adaptive_ui/testing.dart';
///
/// void main() {
///   testAdaptiveWidgets(
///     'the dashboard',
///     (tester, viewport) => const DashboardScreen(),
///     viewports: AdaptiveViewports.all,
///   );
/// }
/// ```
library;

export 'src/testing/adaptive_test.dart';
