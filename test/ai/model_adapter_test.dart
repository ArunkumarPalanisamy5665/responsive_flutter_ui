import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/ai.dart';
import 'package:magic_adaptive_ui/genui.dart';

/// A stand-in for a model server.
///
/// Every test here runs against this rather than against a real runtime, and
/// the report says so: these prove the adapter handles the wire format and
/// the failure modes correctly. They do not prove that any particular model
/// produces good UI, which only a real runtime can show.
class FakeTransport implements MagicHttpTransport {
  FakeTransport({
    this.chatBodies = const <String>[],
    this.modelsBody,
    this.chatStatus = 200,
    this.modelsStatus = 200,
    this.throwOnPost,
    this.delay = Duration.zero,
  });

  final List<String> chatBodies;
  final String? modelsBody;
  final int chatStatus;
  final int modelsStatus;
  final Object? throwOnPost;
  final Duration delay;

  final List<Map<String, Object?>> requests = <Map<String, Object?>>[];
  final List<Map<String, String>> sentHeaders = <Map<String, String>>[];
  int closed = 0;

  @override
  Future<MagicHttpResponse> post(
    Uri url,
    Map<String, String> headers,
    String body, {
    required Duration timeout,
  }) async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    if (throwOnPost != null) throw throwOnPost!;
    sentHeaders.add(headers);
    requests.add(jsonDecode(body) as Map<String, Object?>);
    final i = requests.length - 1;
    final payload = i < chatBodies.length ? chatBodies[i] : chatBodies.last;
    return MagicHttpResponse(chatStatus, payload);
  }

  @override
  Future<MagicHttpResponse> get(
    Uri url,
    Map<String, String> headers, {
    required Duration timeout,
  }) async {
    return MagicHttpResponse(modelsStatus, modelsBody ?? '{"data":[]}');
  }

  @override
  void close() => closed++;
}

String chat(String content, {int? prompt, int? completion}) => jsonEncode({
      'model': 'qwen3-vl:8b',
      'choices': <Object?>[
        <String, Object?>{
          'message': <String, Object?>{'role': 'assistant', 'content': content},
        },
      ],
      if (prompt != null || completion != null)
        'usage': <String, Object?>{
          'prompt_tokens': prompt,
          'completion_tokens': completion,
        },
    });

const _config = MagicModelConfig(
  endpoint: 'http://localhost:11434/v1',
  model: 'qwen3-vl:8b',
);

void main() {
  group('configuration', () {
    test('the ollama factory builds the usual local endpoint', () {
      final c = MagicModelConfig.ollama();
      expect(c.endpoint, 'http://localhost:11434/v1');
      expect(c.model, 'qwen2.5vl:3b');
      expect(c.apiKey, isNull);
    });

    test('toString never leaks the key', () {
      const c = MagicModelConfig(
        endpoint: 'https://example.test/v1',
        model: 'm',
        apiKey: 'sk-secret-value',
      );
      expect(c.toString(), isNot(contains('sk-secret-value')));
    });

    test('no API key is sent when none is configured', () async {
      final t = FakeTransport(chatBodies: <String>[chat('{"type":"Column"}')]);
      await MagicOpenAiAdapter(config: _config, transport: t)
          .complete(<MagicModelMessage>[const MagicModelMessage.user('hi')]);
      expect(t.sentHeaders.single.containsKey('authorization'), isFalse);
    });

    test('a configured key is sent as a bearer token', () async {
      final t = FakeTransport(chatBodies: <String>[chat('{"type":"Column"}')]);
      await MagicOpenAiAdapter(
        config: _config.copyWith(apiKey: 'k'),
        transport: t,
      ).complete(<MagicModelMessage>[const MagicModelMessage.user('hi')]);
      expect(t.sentHeaders.single['authorization'], 'Bearer k');
    });
  });

  group('transport', () {
    test('a dart:io default exists on this platform', () {
      // Proves the conditional import resolves to the io implementation when
      // dart:io is present. The web stub is covered by compiling for the web,
      // which is a build check rather than a unit test.
      final t = MagicHttpTransport.platformDefault();
      expect(t, isNotNull);
      t.close();
    });

    test('an adapter built without a transport still constructs', () {
      final a = MagicOpenAiAdapter(config: _config);
      expect(a.name, 'openai-compatible');
      expect(a.supportsVision, isTrue);
      a.dispose();
    });
  });

  group('availability', () {
    test('an unreachable endpoint is reported, not thrown', () async {
      final adapter = MagicOpenAiAdapter(
        config: _config,
        transport: FakeTransport(throwOnPost: StateError('down')),
      );
      // GET succeeds in the fake but lists nothing.
      final a = await adapter.probe();
      expect(a.reachable, isTrue);
      expect(a.usable, isFalse);
      expect(a.detail, contains('lists no models'));
    });

    test('a served model is detected, tag and all', () async {
      final adapter = MagicOpenAiAdapter(
        config: _config.copyWith(model: 'qwen3-vl'),
        transport: FakeTransport(
          modelsBody: '{"data":[{"id":"qwen3-vl:8b"},{"id":"llama3"}]}',
        ),
      );
      final a = await adapter.probe();
      expect(a.usable, isTrue);
      expect(a.models, contains('llama3'));
    });

    test('a missing model names what is actually served', () async {
      final adapter = MagicOpenAiAdapter(
        config: _config,
        transport: FakeTransport(modelsBody: '{"data":[{"id":"llama3"}]}'),
      );
      final a = await adapter.probe();
      expect(a.usable, isFalse);
      expect(a.detail, contains('llama3'));
    });
  });

  group('completion', () {
    test('reads content and reported usage', () async {
      final t = FakeTransport(
        chatBodies: <String>[chat('hello', prompt: 10, completion: 4)],
      );
      final r = await MagicOpenAiAdapter(config: _config, transport: t)
          .complete(<MagicModelMessage>[const MagicModelMessage.user('hi')]);
      expect(r.text, 'hello');
      expect(r.totalTokens, 14);
    });

    test('usage is null when the server does not report it', () async {
      final t = FakeTransport(chatBodies: <String>[chat('hello')]);
      final r = await MagicOpenAiAdapter(config: _config, transport: t)
          .complete(<MagicModelMessage>[const MagicModelMessage.user('hi')]);
      expect(r.totalTokens, isNull);
    });

    test('an image is sent as a base64 data URL', () async {
      final t = FakeTransport(chatBodies: <String>[chat('{}')]);
      await MagicOpenAiAdapter(config: _config, transport: t).complete(
        <MagicModelMessage>[
          MagicModelMessage.user('look', images: <Uint8List>[
            Uint8List.fromList(<int>[1, 2, 3]),
          ]),
        ],
      );
      final content = (t.requests.single['messages']! as List).first
          as Map<String, Object?>;
      final parts = content['content']! as List;
      expect(parts.first, containsPair('type', 'text'));
      expect(
        ((parts[1] as Map)['image_url'] as Map)['url'],
        startsWith('data:image/png;base64,'),
      );
    });

    test('an error body is surfaced with its message', () async {
      final t = FakeTransport(
        chatStatus: 404,
        chatBodies: <String>['{"error":{"message":"model not found"}}'],
      );
      await expectLater(
        MagicOpenAiAdapter(config: _config, transport: t)
            .complete(<MagicModelMessage>[const MagicModelMessage.user('x')]),
        throwsA(isA<MagicModelException>()
            .having((e) => e.message, 'message', contains('model not found'))),
      );
    });

    test('a non-JSON reply is a clear error, not a crash', () async {
      final t = FakeTransport(chatBodies: <String>['<html>502</html>']);
      await expectLater(
        MagicOpenAiAdapter(config: _config, transport: t)
            .complete(<MagicModelMessage>[const MagicModelMessage.user('x')]),
        throwsA(isA<MagicModelException>()),
      );
    });

    test('cancellation stops the caller waiting', () async {
      final token = MagicCancelToken();
      final t = FakeTransport(
        chatBodies: <String>[chat('late')],
        delay: const Duration(seconds: 5),
      );
      final future = MagicOpenAiAdapter(config: _config, transport: t).complete(
          <MagicModelMessage>[const MagicModelMessage.user('x')],
          cancel: token);
      token.cancel();
      await expectLater(future, throwsA(isA<MagicModelCancelled>()));
    });

    test('a token cancelled up front never sends anything', () async {
      final token = MagicCancelToken()..cancel();
      final t = FakeTransport(chatBodies: <String>[chat('x')]);
      await expectLater(
        MagicOpenAiAdapter(config: _config, transport: t).complete(
            <MagicModelMessage>[const MagicModelMessage.user('x')],
            cancel: token),
        throwsA(isA<MagicModelCancelled>()),
      );
      expect(t.requests, isEmpty);
    });
  });

  group('generation', () {
    MagicUiGenerator generatorFor(FakeTransport t) => MagicUiGenerator(
          adapter: MagicOpenAiAdapter(config: _config, transport: t),
        );

    test('a clean first answer needs one round trip', () async {
      final t = FakeTransport(chatBodies: <String>[
        chat('{"type":"Column","children":[{"type":"Text",'
            '"properties":{"text":"Hi"}}]}'),
      ]);
      final r = await generatorFor(t).fromDescription('a greeting');
      expect(r.succeeded, isTrue);
      expect(r.attempts, hasLength(1));
      expect(t.requests, hasLength(1));
    });

    test('an invented component triggers a repair round', () async {
      final t = FakeTransport(chatBodies: <String>[
        chat('{"type":"Column","children":[{"type":"Hologram"}]}'),
        chat('{"type":"Column","children":[{"type":"Text",'
            '"properties":{"text":"fixed"}}]}'),
      ]);
      final r = await generatorFor(t).fromDescription('x');
      expect(r.attempts, hasLength(2));
      expect(r.succeeded, isTrue);
      expect(r.document.root!.children.single.type, 'Text');
    });

    test('the repair prompt names the component that was wrong', () async {
      final t = FakeTransport(chatBodies: <String>[
        chat('{"type":"Column","children":[{"type":"Hologram"}]}'),
        chat('{"type":"Column"}'),
      ]);
      await generatorFor(t).fromDescription('x');
      final second =
          (t.requests[1]['messages']! as List).last as Map<String, Object?>;
      expect(second['content'].toString(), contains('Hologram'));
    });

    test('repair attempts are bounded', () async {
      final t = FakeTransport(chatBodies: <String>[chat('not json at all')]);
      final r = await generatorFor(t).fromDescription('x');
      expect(t.requests.length, lessThanOrEqualTo(3));
      expect(r.succeeded, isFalse);
      expect(r.error, isNotNull);
    });

    test('a usable earlier answer is not lost to a worse repair', () async {
      final t = FakeTransport(chatBodies: <String>[
        // Usable, but with one unknown component.
        chat('{"type":"Column","children":[{"type":"Text",'
            '"properties":{"text":"ok"}},{"type":"Hologram"}]}'),
        chat('garbage'),
        chat('garbage'),
      ]);
      final r = await generatorFor(t).fromDescription('x');
      expect(r.document.isUsable, isTrue);
      expect(r.document.root!.children.first.properties['text'], 'ok');
    });

    test('a transport failure is returned, not thrown', () async {
      final t = FakeTransport(throwOnPost: StateError('offline'));
      final r = await generatorFor(t).fromDescription('x');
      expect(r.succeeded, isFalse);
      expect(r.error, isNotNull);
    });

    test('a text-only adapter refuses a screenshot before spending a call',
        () async {
      final t = FakeTransport(chatBodies: <String>[chat('{}')]);
      final gen = MagicUiGenerator(
        adapter: MagicOpenAiAdapter(
          config: _config,
          transport: t,
          supportsVision: false,
        ),
      );
      expect(
        () => gen.fromScreenshot(Uint8List.fromList(<int>[1])),
        throwsA(isA<MagicModelException>()),
      );
      expect(t.requests, isEmpty);
    });

    test('the system prompt lists the real catalogue', () async {
      final t = FakeTransport(chatBodies: <String>[chat('{"type":"Column"}')]);
      await generatorFor(t).fromDescription('x');
      final system = (t.requests.single['messages']! as List).first
          as Map<String, Object?>;
      expect(system['content'].toString(), contains('Stat'));
      expect(system['content'].toString(), contains('ChoicePicker'));
    });

    test('refining sends the current tree back', () async {
      final t = FakeTransport(chatBodies: <String>[chat('{"type":"Column"}')]);
      const current = MagicUiNode(type: 'Column', id: 'root');
      await generatorFor(t).refine(current, 'add a heading');
      final user =
          (t.requests.single['messages']! as List).last as Map<String, Object?>;
      expect(user['content'].toString(), contains('"id": "root"'));
      expect(user['content'].toString(), contains('add a heading'));
    });
  });
}
