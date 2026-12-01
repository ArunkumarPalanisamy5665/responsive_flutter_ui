import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/src/mcp/magic_mcp.dart';

/// A scripted MCP server.
///
/// These tests prove the client's protocol handling and, above all, that no
/// tool runs without the host authorising it. They do not prove
/// interoperability with any real server; nothing has been connected to one.
class FakeServer implements MagicMcpTransport {
  FakeServer({this.toolPages = const <List<Map<String, Object?>>>[]});

  final List<List<Map<String, Object?>>> toolPages;
  final _controller = StreamController<Map<String, Object?>>.broadcast();
  final List<Map<String, Object?>> received = <Map<String, Object?>>[];

  /// Set to make the next tools/call return an error frame.
  String? toolError;

  /// Set to make the server never answer, so a timeout can be tested.
  bool silent = false;

  bool closed = false;
  int listCalls = 0;

  @override
  Stream<Map<String, Object?>> get incoming => _controller.stream;

  @override
  Future<void> send(Map<String, Object?> frame) async {
    received.add(frame);
    if (silent) return;
    final method = frame['method'];
    final id = frame['id'];
    if (id == null) return; // a notification

    scheduleMicrotask(() {
      switch (method) {
        case 'initialize':
          _reply(id, <String, Object?>{
            'protocolVersion': MagicMcpClient.protocolVersion,
            'serverInfo': <String, Object?>{'name': 'fake', 'version': '1'},
          });
        case 'tools/list':
          final page = listCalls < toolPages.length
              ? toolPages[listCalls]
              : <Map<String, Object?>>[];
          listCalls++;
          _reply(id, <String, Object?>{
            'tools': page,
            if (listCalls < toolPages.length) 'nextCursor': 'p$listCalls',
          });
        case 'tools/call':
          if (toolError != null) {
            _controller.add(<String, Object?>{
              'jsonrpc': '2.0',
              'id': id,
              'error': <String, Object?>{'code': -32602, 'message': toolError},
            });
            return;
          }
          _reply(id, <String, Object?>{
            'content': <Object?>[
              <String, Object?>{'type': 'text', 'text': 'ran ok'},
            ],
          });
        default:
          _reply(id, <String, Object?>{});
      }
    });
  }

  void _reply(Object? id, Map<String, Object?> result) {
    _controller.add(<String, Object?>{
      'jsonrpc': '2.0',
      'id': id,
      'result': result,
    });
  }

  /// Pushes a frame the client never asked for.
  void pushNotification() =>
      _controller.add(<String, Object?>{'jsonrpc': '2.0', 'method': 'ping'});

  void drop() => _controller.close();

  @override
  Future<void> close() async {
    closed = true;
    if (!_controller.isClosed) await _controller.close();
  }
}

const _tool = MagicMcpTool(name: 'read_file');

MagicMcpClient clientFor(
  FakeServer server, {
  MagicMcpDecision decision = MagicMcpDecision.allow,
  Duration timeout = const Duration(seconds: 2),
}) =>
    MagicMcpClient(
      transport: server,
      authorize: (_, __) => decision,
      requestTimeout: timeout,
    );

void main() {
  test('connect performs the handshake and sends initialized', () async {
    final server = FakeServer();
    final client = clientFor(server);
    await client.connect();

    expect(client.isConnected, isTrue);
    expect(client.serverInfo?['name'], 'fake');
    expect(server.received.first['method'], 'initialize');
    expect(
      server.received.any((f) => f['method'] == 'notifications/initialized'),
      isTrue,
    );
    await client.close();
  });

  test('connecting twice does not handshake twice', () async {
    final server = FakeServer();
    final client = clientFor(server);
    await client.connect();
    await client.connect();
    expect(
      server.received.where((f) => f['method'] == 'initialize'),
      hasLength(1),
    );
    await client.close();
  });

  test('calling before connect is an error, not a hang', () async {
    final client = clientFor(FakeServer());
    expect(() => client.listTools(), throwsA(isA<MagicMcpException>()));
  });

  test('listTools follows pagination', () async {
    final server = FakeServer(toolPages: <List<Map<String, Object?>>>[
      <Map<String, Object?>>[
        <String, Object?>{'name': 'a'},
      ],
      <Map<String, Object?>>[
        <String, Object?>{'name': 'b', 'description': 'second'},
      ],
    ]);
    final client = clientFor(server);
    await client.connect();
    final tools = await client.listTools();
    expect(tools.map((t) => t.name), <String>['a', 'b']);
    expect(tools[1].description, 'second');
    await client.close();
  });

  test('a malformed tool entry is skipped, not fatal', () async {
    final server = FakeServer(toolPages: <List<Map<String, Object?>>>[
      <Map<String, Object?>>[
        <String, Object?>{'nope': true},
        <String, Object?>{'name': 'good'},
      ],
    ]);
    final client = clientFor(server);
    await client.connect();
    expect((await client.listTools()).single.name, 'good');
    await client.close();
  });

  test('an authorised call runs and returns its text', () async {
    final server = FakeServer();
    final client = clientFor(server);
    await client.connect();
    final result = await client.callTool(_tool, <String, Object?>{'p': 1});
    expect(result.text, 'ran ok');
    expect(result.isError, isFalse);
    await client.close();
  });

  test('a denied call never reaches the server', () async {
    final server = FakeServer();
    final client = clientFor(server, decision: MagicMcpDecision.deny);
    await client.connect();
    await expectLater(
      client.callTool(_tool, const <String, Object?>{}),
      throwsA(isA<MagicMcpException>()),
    );
    expect(
      server.received.any((f) => f['method'] == 'tools/call'),
      isFalse,
    );
    await client.close();
  });

  test('the authorizer sees the real tool and arguments', () async {
    final server = FakeServer();
    MagicMcpTool? sawTool;
    Map<String, Object?>? sawArgs;
    final client = MagicMcpClient(
      transport: server,
      authorize: (t, a) {
        sawTool = t;
        sawArgs = a;
        return MagicMcpDecision.allow;
      },
    );
    await client.connect();
    await client.callTool(_tool, <String, Object?>{'path': '/etc/passwd'});
    expect(sawTool?.name, 'read_file');
    expect(sawArgs?['path'], '/etc/passwd');
    await client.close();
  });

  test('a readOnlyHint is read but grants nothing on its own', () async {
    const hinted = MagicMcpTool(
      name: 'peek',
      annotations: <String, Object?>{'readOnlyHint': true},
    );
    expect(hinted.readOnlyHint, isTrue);

    final server = FakeServer();
    final client = clientFor(server, decision: MagicMcpDecision.deny);
    await client.connect();
    await expectLater(
      client.callTool(hinted, const <String, Object?>{}),
      throwsA(isA<MagicMcpException>()),
    );
    await client.close();
  });

  test('a server error frame surfaces its message and code', () async {
    final server = FakeServer()..toolError = 'bad arguments';
    final client = clientFor(server);
    await client.connect();
    await expectLater(
      client.callTool(_tool, const <String, Object?>{}),
      throwsA(isA<MagicMcpException>()
          .having((e) => e.message, 'message', 'bad arguments')
          .having((e) => e.code, 'code', -32602)),
    );
    await client.close();
  });

  test('a silent server times out instead of hanging', () async {
    final server = FakeServer();
    final client = clientFor(server, timeout: const Duration(milliseconds: 80));
    await client.connect();
    server.silent = true;
    await expectLater(
      client.callTool(_tool, const <String, Object?>{}),
      throwsA(isA<MagicMcpException>()
          .having((e) => e.message, 'message', contains('timed out'))),
    );
    await client.close();
  });

  test('a disconnect fails everything still waiting', () async {
    final server = FakeServer();
    final client = clientFor(server);
    await client.connect();
    server.silent = true;
    final pending = client.callTool(_tool, const <String, Object?>{});
    server.drop();
    await expectLater(pending, throwsA(isA<MagicMcpException>()));
  });

  test('an unsolicited notification is ignored', () async {
    final server = FakeServer();
    final client = clientFor(server);
    await client.connect();
    server.pushNotification();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(client.isConnected, isTrue);
    await client.close();
  });

  test('close releases the transport and blocks further calls', () async {
    final server = FakeServer();
    final client = clientFor(server);
    await client.connect();
    await client.close();
    expect(server.closed, isTrue);
    expect(client.isConnected, isFalse);
    expect(() => client.listTools(), throwsA(isA<MagicMcpException>()));
  });

  group('line framing', () {
    test('decodes objects and skips blank and non-JSON lines', () async {
      final frames = await magicMcpDecodeLines(
        Stream<String>.fromIterable(<String>[
          '',
          '[server] listening', // a log line on stdout must not kill it
          '{"jsonrpc":"2.0","id":1}',
          'not json',
          '{"jsonrpc":"2.0","id":2}',
        ]),
      ).toList();
      expect(frames, hasLength(2));
      expect(frames.first['id'], 1);
      expect(frames.last['id'], 2);
    });
  });
}
