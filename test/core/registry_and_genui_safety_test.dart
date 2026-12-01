import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/genui.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

void main() {
  tearDown(MagicAdaptiveRegistry.reset);

  testWidgets(
      'MagicAdaptiveRegistry returns null for unknown view and cleans up on dispose',
      (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: MagicAdaptive.builder(),
        home: const SizedBox(),
      ),
    );
    expect(MagicAdaptiveRegistry.registeredViewIds, isNotEmpty);
    expect(MagicAdaptiveRegistry.metricsForView(999999), isNull);

    // Unmount MagicAdaptiveApp and verify its registry entry is removed.
    await tester.pumpWidget(const SizedBox());
    expect(MagicAdaptiveRegistry.registeredViewIds, isEmpty);
  });

  testWidgets(
      'disposing one MagicAdaptiveApp keeps a sibling wrapper registered', (
    tester,
  ) async {
    var showSecond = true;
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) => Directionality(
          textDirection: TextDirection.ltr,
          child: Column(
            children: <Widget>[
              const Expanded(
                child: MagicAdaptiveApp(child: SizedBox()),
              ),
              if (showSecond)
                const Expanded(
                  child: MagicAdaptiveApp(child: SizedBox()),
                ),
              GestureDetector(
                onTap: () => setState(() => showSecond = false),
                child: const Text('Hide second'),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(MagicAdaptiveRegistry.registeredViewIds, isNotEmpty);

    await tester.tap(find.text('Hide second'));
    await tester.pumpAndSettle();
    expect(MagicAdaptiveRegistry.registeredViewIds, isNotEmpty);
  });

  testWidgets('GenUI rejects NaN/Infinity heights and keeps siblings visible', (
    tester,
  ) async {
    final issues = <MagicUiIssue>[];
    final doc = MagicUiDocument.fromJson(<String, Object?>{
      'type': 'Column',
      'children': <Object?>[
        <String, Object?>{
          'type': 'Image',
          'properties': <String, Object?>{'url': '', 'height': 'NaN'},
        },
        <String, Object?>{
          'type': 'Text',
          'properties': <String, Object?>{'text': 'Sibling still renders'},
        },
      ],
    });

    await tester.pumpWidget(
      MaterialApp(
        builder: MagicAdaptive.builder(),
        home: Scaffold(
          body: MagicUiView(
            document: doc,
            registry: magicUiCatalog(),
            onIssues: issues.addAll,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Sibling still renders'), findsOneWidget);
    expect(
      issues.any((i) => i.message.contains('finite number')),
      isTrue,
    );
  });

  test('MagicUiNode.fromJson caps total node count at maxNodes', () {
    final issues = <MagicUiIssue>[];
    final manyChildren = List<Object?>.generate(
      MagicUiNode.maxNodes + 25,
      (i) => <String, Object?>{
        'type': 'Text',
        'properties': <String, Object?>{'text': 'Item $i'},
      },
    );
    final root = MagicUiNode.fromJson(
      <String, Object?>{'type': 'Column', 'children': manyChildren},
      issues,
    );

    expect(root, isNotNull);
    expect(root!.children.length, lessThan(manyChildren.length));
    expect(
      issues.where((i) => i.message.contains('node count exceeded')),
      hasLength(1),
    );
  });

  test('MagicUiNode.fromJson caps wide children beyond maxDepth at maxNodes',
      () {
    final issues = <MagicUiIssue>[];
    final tooDeepChildren = List<Object?>.generate(
      MagicUiNode.maxNodes + 25,
      (i) => <String, Object?>{
        'type': 'Text',
        'properties': <String, Object?>{'text': 'Deep $i'},
      },
    );
    Map<String, Object?> node = <String, Object?>{
      'type': 'Column',
      'children': tooDeepChildren,
    };
    for (var d = 0; d < MagicUiNode.maxDepth; d++) {
      node = <String, Object?>{
        'type': 'Column',
        'children': <Object?>[node],
      };
    }

    final root = MagicUiNode.fromJson(node, issues);

    expect(root, isNotNull);
    expect(
      issues.where((i) => i.message.contains('nesting deeper than')),
      hasLength(lessThan(MagicUiNode.maxNodes)),
    );
    expect(
      issues.where((i) => i.message.contains('node count exceeded')),
      hasLength(1),
    );
  });
}
