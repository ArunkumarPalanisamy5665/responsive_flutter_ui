import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

void main() {
  group('BreakpointConfig tests', () {
    const config = BreakpointConfig();

    test('resolves standard mobile viewports to compact', () {
      expect(config.resolve(320), BreakpointClass.compact);
      expect(config.resolve(390), BreakpointClass.compact);
      expect(config.resolve(599), BreakpointClass.compact);
    });

    test('resolves tablet viewports to medium', () {
      expect(config.resolve(600), BreakpointClass.medium);
      expect(config.resolve(768), BreakpointClass.medium);
      expect(config.resolve(1023), BreakpointClass.medium);
    });

    test('resolves small desktop and landscape tablets to expanded', () {
      expect(config.resolve(1024), BreakpointClass.expanded);
      expect(config.resolve(1280), BreakpointClass.expanded);
      expect(config.resolve(1439), BreakpointClass.expanded);
    });

    test('resolves large desktop displays to large', () {
      expect(config.resolve(1440), BreakpointClass.large);
      expect(config.resolve(1920), BreakpointClass.large);
      expect(config.resolve(2560), BreakpointClass.large);
    });

    test('custom thresholds resolve correctly', () {
      const customConfig = BreakpointConfig(
        compactMax: 480,
        mediumMax: 900,
        expandedMax: 1200,
      );

      expect(customConfig.resolve(450), BreakpointClass.compact);
      expect(customConfig.resolve(500), BreakpointClass.medium);
      expect(customConfig.resolve(1000), BreakpointClass.expanded);
      expect(customConfig.resolve(1300), BreakpointClass.large);
    });
  });
}
