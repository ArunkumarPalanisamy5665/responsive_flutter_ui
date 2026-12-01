import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/genui.dart';

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  group('reading a description', () {
    test('a bare node is accepted', () {
      final doc = MagicUiDocument.parse('{"type":"Column"}');
      expect(doc.isUsable, isTrue);
      expect(doc.root!.type, 'Column');
      expect(doc.issues, isEmpty);
    });

    test('an envelope with a root key is accepted', () {
      final doc = MagicUiDocument.parse('{"root":{"type":"Column"}}');
      expect(doc.root!.type, 'Column');
    });

    test('a fenced reply from a chat model is accepted', () {
      // Models add fences even when told not to. Failing on that would make
      // the integration unusable for reasons that have nothing to do with UI.
      final doc = MagicUiDocument.parse(
        'Here you go:\n```json\n{"type":"Column"}\n```\n',
      );
      expect(doc.isUsable, isTrue);
    });

    test('invalid JSON is reported, not thrown', () {
      final doc = MagicUiDocument.parse('{"type": ');
      expect(doc.isUsable, isFalse);
      expect(doc.errors, isNotEmpty);
    });

    test('a node without a type is rejected', () {
      final doc = MagicUiDocument.parse('{"properties":{}}');
      expect(doc.isUsable, isFalse);
    });

    test('one bad child does not lose its siblings', () {
      final doc = MagicUiDocument.parse('''
        {"type":"Column","children":[
          {"type":"Text","properties":{"text":"kept"}},
          {"no_type": true},
          {"type":"Text","properties":{"text":"also kept"}}
        ]}''');
      expect(doc.root!.children, hasLength(2));
      expect(doc.errors, hasLength(1));
    });

    test('runaway nesting is cut off rather than overflowing the stack', () {
      var json = '{"type":"Text"}';
      for (var i = 0; i < MagicUiNode.maxDepth + 5; i++) {
        json = '{"type":"Column","children":[$json]}';
      }
      final doc = MagicUiDocument.parse(json);
      expect(doc.issues.any((i) => i.message.contains('nesting')), isTrue);
    });

    test('a tree survives a round trip through JSON', () {
      const source = '{"type":"Column","id":"a","properties":{"gap":8},'
          '"children":[{"type":"Text","properties":{"text":"hi"}}]}';
      final once = MagicUiDocument.parse(source).root!;
      final twice = MagicUiDocument.fromJson(once.toJson()).root!;
      expect(twice.type, once.type);
      expect(twice.id, once.id);
      expect(twice.children.single.properties['text'], 'hi');
    });
  });

  group('the data model', () {
    test('reads and writes nested paths', () {
      final data = MagicUiDataModel(<String, Object?>{
        'user': <String, Object?>{'name': 'Ada'},
      });
      expect(data.read('user/name'), 'Ada');
      expect(data.read('/user/name'), 'Ada');
      data.write('user/name', 'Grace');
      expect(data.read('user/name'), 'Grace');
    });

    test('reads list indices', () {
      final data = MagicUiDataModel(<String, Object?>{
        'rows': <Object?>['a', 'b'],
      });
      expect(data.read('rows/1'), 'b');
      expect(data.read('rows/9'), isNull);
    });

    test('a missing path reads null rather than throwing', () {
      expect(MagicUiDataModel().read('nothing/here/at/all'), isNull);
    });

    test('creates intermediate maps on write', () {
      final data = MagicUiDataModel();
      data.write('a/b/c', 1);
      expect(data.read('a/b/c'), 1);
    });

    test('writing the same value does not notify', () {
      final data = MagicUiDataModel(<String, Object?>{'n': 1});
      var notifications = 0;
      data.addListener(() => notifications++);
      data.write('n', 1);
      expect(notifications, 0);
      data.write('n', 2);
      expect(notifications, 1);
    });
  });

  group('bindings', () {
    final data = MagicUiDataModel(<String, Object?>{
      'user': <String, Object?>{'name': 'Ada'},
      'rows': <Object?>[1, 2, 3],
    });

    test('interpolates inside a longer string', () {
      expect(MagicUiBinding.resolve(r'Hi ${user/name}!', data), 'Hi Ada!');
    });

    test('a whole-string reference keeps the underlying type', () {
      expect(MagicUiBinding.resolve(r'${rows}', data), isA<List<Object?>>());
    });

    test('an unknown path becomes empty, not the literal text', () {
      expect(MagicUiBinding.resolve(r'[${nope}]', data), '[]');
    });

    test('a plain string is returned unchanged', () {
      expect(MagicUiBinding.resolve('plain', data), 'plain');
    });
  });

  group('rendering', () {
    testWidgets('builds the catalogue components', (tester) async {
      final doc = MagicUiDocument.parse('''
        {"type":"Column","children":[
          {"type":"Text","properties":{"text":"Overview","role":"headlineSmall"}},
          {"type":"Grid","children":[
            {"type":"Stat","properties":{"label":"Revenue","value":"42"}}
          ]},
          {"type":"Button","properties":{"label":"Go"}}
        ]}''');
      await tester.pumpWidget(_host(
        MagicUiView(document: doc, registry: magicUiCatalog()),
      ));
      expect(find.text('Overview'), findsOneWidget);
      expect(find.text('Revenue'), findsOneWidget);
      expect(find.text('42'), findsOneWidget);
      expect(find.text('Go'), findsOneWidget);
    });

    testWidgets('an unknown component renders a visible placeholder',
        (tester) async {
      // Silently dropping it would leave a hole the author cannot see.
      final doc = MagicUiDocument.parse(
        '{"type":"Column","children":[{"type":"Hologram"}]}',
      );
      var reported = <MagicUiIssue>[];
      await tester.pumpWidget(_host(MagicUiView(
        document: doc,
        registry: magicUiCatalog(),
        onIssues: (i) => reported = i,
      )));
      await tester.pump();
      expect(find.textContaining('Unsupported: Hologram'), findsOneWidget);
      expect(reported.any((i) => i.message.contains('Hologram')), isTrue);
    });

    testWidgets('a component that throws does not take the screen with it',
        (tester) async {
      final registry = magicUiCatalog().extendedWith(<MagicUiComponent>[
        MagicUiComponent(
          name: 'Explodes',
          builder: (context, ui) => throw StateError('boom'),
        ),
      ]);
      final doc = MagicUiDocument.parse('''
        {"type":"Column","children":[
          {"type":"Explodes"},
          {"type":"Text","properties":{"text":"still here"}}
        ]}''');
      await tester.pumpWidget(_host(
        MagicUiView(document: doc, registry: registry),
      ));
      expect(find.text('still here'), findsOneWidget);
    });

    testWidgets('text binds to the data model and follows updates',
        (tester) async {
      final data = MagicUiDataModel(<String, Object?>{'n': 'one'});
      final doc = MagicUiDocument.parse(
        r'{"type":"Text","properties":{"text":"${n}"}}',
      );
      await tester.pumpWidget(_host(MagicUiView(
        document: doc,
        registry: magicUiCatalog(),
        data: data,
      )));
      expect(find.text('one'), findsOneWidget);
      data.write('n', 'two');
      await tester.pump();
      expect(find.text('two'), findsOneWidget);
    });

    testWidgets('an input writes back and raises an event', (tester) async {
      final data =
          MagicUiDataModel(<String, Object?>{'form': <String, Object?>{}});
      final events = <MagicUiEvent>[];
      final doc = MagicUiDocument.parse(r'''
        {"type":"TextField","id":"email",
         "properties":{"label":"Email","value":"${form/email}",
                       "onChanged":"emailChanged"}}''');
      await tester.pumpWidget(_host(MagicUiView(
        document: doc,
        registry: magicUiCatalog(),
        data: data,
        onEvent: events.add,
      )));
      await tester.enterText(find.byType(TextField), 'a@b.c');
      await tester.pump();
      expect(data.read('form/email'), 'a@b.c');
      expect(events.single.name, 'emailChanged');
      expect(events.single.nodeId, 'email');
    });

    testWidgets('a disabled button raises nothing', (tester) async {
      final events = <MagicUiEvent>[];
      final doc = MagicUiDocument.parse(
        '{"type":"Button","properties":{"label":"No","enabled":false}}',
      );
      await tester.pumpWidget(_host(MagicUiView(
        document: doc,
        registry: magicUiCatalog(),
        onEvent: events.add,
      )));
      await tester.tap(find.text('No'));
      await tester.pump();
      expect(events, isEmpty);
    });

    testWidgets('an unknown icon name warns instead of substituting quietly',
        (tester) async {
      var reported = <MagicUiIssue>[];
      final doc = MagicUiDocument.parse(
        '{"type":"Icon","properties":{"name":"definitely_not_an_icon"}}',
      );
      await tester.pumpWidget(_host(MagicUiView(
        document: doc,
        registry: magicUiCatalog(),
        onIssues: (i) => reported = i,
      )));
      await tester.pump();
      expect(reported.any((i) => i.message.contains('no icon named')), isTrue);
    });

    testWidgets('the grid reflows instead of overflowing a phone',
        (tester) async {
      tester.view.physicalSize = const Size(360, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final doc = MagicUiDocument.parse('''
        {"type":"Grid","properties":{"minItemWidth":160},"children":[
          {"type":"Stat","properties":{"label":"A","value":"1"}},
          {"type":"Stat","properties":{"label":"B","value":"2"}},
          {"type":"Stat","properties":{"label":"C","value":"3"}},
          {"type":"Stat","properties":{"label":"D","value":"4"}}
        ]}''');
      await tester.pumpWidget(_host(SingleChildScrollView(
        child: MagicUiView(document: doc, registry: magicUiCatalog()),
      )));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('A'), findsOneWidget);
      expect(find.text('D'), findsOneWidget);
    });
  });

  group('the registry', () {
    test('describe() lists every component for a prompt', () {
      final text = magicUiCatalog().describe();
      expect(text, contains('Stat'));
      expect(text, contains('(container)'));
    });

    test('extendedWith does not mutate the original', () {
      final base = magicUiCatalog();
      final before = base.names.length;
      base.extendedWith(<MagicUiComponent>[
        MagicUiComponent(name: 'X', builder: (c, u) => const SizedBox()),
      ]);
      expect(base.names.length, before);
      expect(base.contains('X'), isFalse);
    });
  });
}
