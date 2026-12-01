import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

void main() {
  group('BreakpointConfig tests', () {
    const config = BreakpointConfig();

    test('resolves standard mobile viewports to compact', () {
      expect(config.resolve(320), BreakpointClass.compact);
      expect(config.resolve(390), BreakpointClass.compact);
      expect(config.resolve(599), BreakpointClass.compact);
      expect(config.resolve(599.5), BreakpointClass.compact);
      expect(config.resolve(599.999), BreakpointClass.compact);
    });

    test('resolves tablet viewports to medium', () {
      expect(config.resolve(600), BreakpointClass.medium);
      expect(config.resolve(768), BreakpointClass.medium);
      expect(config.resolve(1023), BreakpointClass.medium);
      expect(config.resolve(1023.5), BreakpointClass.medium);
      expect(config.resolve(1023.999), BreakpointClass.medium);
    });

    test('resolves small desktop and landscape tablets to expanded', () {
      expect(config.resolve(1024), BreakpointClass.expanded);
      expect(config.resolve(1280), BreakpointClass.expanded);
      expect(config.resolve(1439), BreakpointClass.expanded);
      expect(config.resolve(1439.5), BreakpointClass.expanded);
      expect(config.resolve(1439.999), BreakpointClass.expanded);
    });

    test('resolves large desktop displays to large', () {
      expect(config.resolve(1440), BreakpointClass.large);
      expect(config.resolve(1920), BreakpointClass.large);
      expect(config.resolve(2560), BreakpointClass.large);
    });

    test('custom thresholds resolve with exclusive upper bounds', () {
      const customConfig = BreakpointConfig(
        compactMax: 480,
        mediumMax: 900,
        expandedMax: 1200,
      );

      expect(customConfig.resolve(479.5), BreakpointClass.compact);
      expect(customConfig.resolve(480), BreakpointClass.medium);
      expect(customConfig.resolve(899.5), BreakpointClass.medium);
      expect(customConfig.resolve(900), BreakpointClass.expanded);
      expect(customConfig.resolve(1199.5), BreakpointClass.expanded);
      expect(customConfig.resolve(1200), BreakpointClass.large);
    });
  });
}
