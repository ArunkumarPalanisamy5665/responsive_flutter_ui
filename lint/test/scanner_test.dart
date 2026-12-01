import 'package:magic_adaptive_ui_lint/src/scanner.dart';
import 'package:test/test.dart';

void main() {
  final scanner = ResponsiveScanner();

  List<ResponsiveRisk> scan(String source) => scanner.scanSource(source);

  Iterable<ResponsiveRisk> ofRule(List<ResponsiveRisk> risks, String rule) =>
      risks.where((r) => r.rule == rule);

  group('fixed dimensions', () {
    test('flags widths at or above the phone threshold', () {
      final risks = scan('''
Widget build() => Container(width: 400.0, height: 600.0);
''');
      expect(ofRule(risks, 'fixed-width'), hasLength(1));
      expect(ofRule(risks, 'fixed-height'), hasLength(1));
    });

    test('ignores small widths that fit any phone', () {
      final risks = scan('Widget build() => SizedBox(width: 48, height: 48);');
      expect(risks, isEmpty);
    });

    test('reports the offending line', () {
      final risks = scan('''
Widget build() {
  return Container(
    width: 500,
  );
}
''');
      expect(risks.single.line, 3);
    });
  });

  group('inflexible rows', () {
    test('flags a row of three rigid children', () {
      final risks = scan('''
Widget build() => Row(
  children: [
    Container(width: 100),
    Container(width: 100),
    Container(width: 100),
  ],
);
''');
      expect(ofRule(risks, 'inflexible-row'), hasLength(1));
    });

    test('accepts a row containing an Expanded', () {
      final risks = scan('''
Widget build() => Row(
  children: [
    Expanded(child: Text('a')),
    Container(width: 100),
    Container(width: 100),
  ],
);
''');
      expect(ofRule(risks, 'inflexible-row'), isEmpty);
    });

    test('does not guess when children are spread', () {
      final risks = scan('''
Widget build() => Row(
  children: [
    ...items,
    Container(width: 10),
    Container(width: 10),
  ],
);
''');
      expect(ofRule(risks, 'inflexible-row'), isEmpty);
    });
  });

  group('unbounded scrollables', () {
    test('flags a ListView directly inside a Column', () {
      final risks = scan('''
Widget build() => Column(
  children: [
    Text('header'),
    ListView(children: []),
  ],
);
''');
      expect(ofRule(risks, 'unbounded-scrollable'), hasLength(1));
    });

    test('flags named constructors such as ListView.builder', () {
      final risks = scan('''
Widget build() => Column(
  children: [
    ListView.builder(itemBuilder: b, itemCount: 2),
  ],
);
''');
      expect(ofRule(risks, 'unbounded-scrollable'), hasLength(1));
    });

    test('accepts a scrollable wrapped in Expanded', () {
      final risks = scan('''
Widget build() => Column(
  children: [
    Expanded(child: ListView(children: [])),
  ],
);
''');
      expect(ofRule(risks, 'unbounded-scrollable'), isEmpty);
    });
  });

  group('typography and viewport fractions', () {
    test('flags a hardcoded fontSize as info', () {
      final risks =
          scan("Widget b() => Text('x', style: TextStyle(fontSize: 22));");
      final found = ofRule(risks, 'fixed-font-size');
      expect(found, hasLength(1));
      expect(found.single.severity, RiskSeverity.info);
    });

    test('flags sizing from a fraction of the whole screen', () {
      final risks = scan('''
Widget build(BuildContext context) => SizedBox(
  width: MediaQuery.of(context).size.width * 0.8,
);
''');
      expect(ofRule(risks, 'viewport-fraction'), hasLength(1));
    });

    test('ignores a full-width multiplier', () {
      final risks = scan('''
Widget build(BuildContext context) => SizedBox(
  width: MediaQuery.of(context).size.width * 1.0,
);
''');
      expect(ofRule(risks, 'viewport-fraction'), isEmpty);
    });
  });

  test('clean responsive code produces no findings', () {
    final risks = scan('''
Widget build(BuildContext context) => AdaptiveContainer(
  child: SmartFlex(
    children: [
      SmartFlexItem(child: Text('a')),
      SmartFlexItem(child: Text('b')),
    ],
  ),
);
''');
    expect(risks, isEmpty);
  });

  test('findings serialise to JSON for CI consumption', () {
    final risks = scan('Widget b() => Container(width: 900);');
    final json = risks.single.toJson();
    expect(json['rule'], 'fixed-width');
    expect(json['severity'], 'warning');
    expect(json['line'], 1);
  });
}
