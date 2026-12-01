import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/src/mcp/magic_mcp.dart';

/// Interoperability against a real MCP server process.
///
/// Unlike `mcp_client_test.dart`, which drives an in-process fake, this
/// starts `tool/mcp_test_server.py` as a separate process and talks to it
/// over real pipes. That covers process startup, stdio framing, partial
/// reads and a server writing to stderr while the protocol runs on stdout.
///
/// Honest scope: the fixture is a server written for this repository, not a
/// third-party implementation, so these tests show the client is correct
/// about the protocol as specified. They do not prove compatibility with the
/// quirks of any particular real-world server.
class StdioTransport implements MagicMcpTransport {
  StdioTransport(this._process) {
    _stdout =
        _process.stdout.transform(utf8.decoder).transform(const LineSplitter());
    _sub = magicMcpDecodeLines(_stdout).listen(
      _controller.add,
      onError: _controller.addError,
      onDone: () {
        if (!_controller.isClosed) _controller.close();
      },
    );
    // A real server logs to stderr. Draining it stops the pipe filling and
    // deadlocking the child.
    _process.stderr.drain<void>();
  }

  final Process _process;
  late final Stream<String> _stdout;
  late final StreamSubscription<Map<String, Object?>> _sub;
  final _controller = StreamController<Map<String, Object?>>.broadcast();

  @override
  Stream<Map<String, Object?>> get incoming => _controller.stream;

  @override
  Future<void> send(Map<String, Object?> frame) async {
    _process.stdin.writeln(jsonEncode(frame));
    await _process.stdin.flush();
  }

  @override
  Future<void> close() async {
    // Order matters, and getting it wrong deadlocks. Cancelling a
    // subscription to a child's stdout does not complete until the child
    // lets go of the pipe, so cancelling before killing waits forever -- and
    // every test that called close() timed out at 30 seconds even though the
    // protocol exchange had already succeeded.
    //
    // So: close stdin to release the child from readline(), kill it, wait
    // for it to actually go (with a SIGKILL fallback so this always
    // returns), and only then tear down the stream.
    try {
      await _process.stdin.close();
    } catch (_) {
      // Already closed; nothing to do.
    }
    _process.kill();
    await _process.exitCode.timeout(
      const Duration(seconds: 5),
      onTimeout: () {
        _process.kill(ProcessSignal.sigkill);
        return -1;
      },
    );
    await _sub.cancel();
    if (!_controller.isClosed) await _controller.close();
  }
}

void main() {
  final server = File('tool/mcp_test_server.py');
  final available = server.existsSync();

  Future<MagicMcpClient> start({
    MagicMcpDecision decision = MagicMcpDecision.allow,
    Duration timeout = const Duration(seconds: 10),
    void Function(MagicMcpTool, Map<String, Object?>)? spy,
  }) async {
    final process = await Process.start(
      'python3',
      <String>['-I', '-u', server.path],
      workingDirectory: Directory.current.path,
    );
    final client = MagicMcpClient(
      transport: StdioTransport(process),
      requestTimeout: timeout,
      authorize: (tool, args) {
        spy?.call(tool, args);
        return decision;
      },
    );
    await client.connect();
    return client;
  }

  group('against a real server process', () {
    test('the handshake negotiates and reports server info', () async {
      final client = await start();
      expect(client.isConnected, isTrue);
      expect(client.serverInfo?['name'], 'magic-test-server');
      await client.close();
    });

    test('tool discovery pages through the whole list', () async {
      // The fixture serves two per page, so this only passes if the client
      // really follows nextCursor.
      final client = await start();
      final tools = await client.listTools();
      expect(
        tools.map((t) => t.name).toList(),
        <String>['echo', 'add', 'slow', 'explode'],
      );
      expect(tools.first.inputSchema['type'], 'object');
      expect(tools.first.readOnlyHint, isTrue);
      await client.close();
    });

    test('a tool call returns its text result', () async {
      final client = await start();
      final tools = await client.listTools();
      final echo = tools.firstWhere((t) => t.name == 'echo');
      final result =
          await client.callTool(echo, <String, Object?>{'text': 'hello'});
      expect(result.text, 'hello');
      expect(result.isError, isFalse);
      await client.close();
    });

    test('structured results come through', () async {
      final client = await start();
      final add = (await client.listTools()).firstWhere((t) => t.name == 'add');
      final result =
          await client.callTool(add, <String, Object?>{'a': 2, 'b': 3});
      expect(result.structured?['sum'], 5);
      await client.close();
    });

    test('a tool that reports failure is surfaced, not thrown', () async {
      final client = await start();
      final boom =
          (await client.listTools()).firstWhere((t) => t.name == 'explode');
      final result = await client.callTool(boom, const <String, Object?>{});
      expect(result.isError, isTrue);
      expect(result.text, contains('failed'));
      await client.close();
    });

    test('a protocol error carries its code', () async {
      final client = await start();
      final echo =
          (await client.listTools()).firstWhere((t) => t.name == 'echo');
      await expectLater(
        client.callTool(echo, <String, Object?>{'text': 42}),
        throwsA(isA<MagicMcpException>().having((e) => e.code, 'code', -32602)),
      );
      await client.close();
    });

    test('a slow tool hits the client timeout', () async {
      final client = await start(timeout: const Duration(milliseconds: 600));
      final slow =
          (await client.listTools()).firstWhere((t) => t.name == 'slow');
      await expectLater(
        client.callTool(slow, const <String, Object?>{}),
        throwsA(isA<MagicMcpException>()
            .having((e) => e.message, 'message', contains('timed out'))),
      );
      await client.close();
    });

    test('a denied tool never reaches the server', () async {
      final allowed = await start();
      final echo =
          (await allowed.listTools()).firstWhere((t) => t.name == 'echo');
      await allowed.close();

      final client = await start(decision: MagicMcpDecision.deny);
      await expectLater(
        client.callTool(echo, <String, Object?>{'text': 'nope'}),
        throwsA(isA<MagicMcpException>()),
      );
      // Still healthy afterwards: a refusal is not a protocol failure.
      final tools = await client.listTools();
      expect(tools, isNotEmpty);
      await client.close();
    });

    test('the authorizer sees the real tool and arguments', () async {
      MagicMcpTool? sawTool;
      Map<String, Object?>? sawArgs;
      final client = await start(spy: (t, a) {
        sawTool = t;
        sawArgs = a;
      });
      final echo =
          (await client.listTools()).firstWhere((t) => t.name == 'echo');
      await client.callTool(echo, <String, Object?>{'text': 'watched'});
      expect(sawTool?.name, 'echo');
      expect(sawArgs?['text'], 'watched');
      await client.close();
    });

    test('the client recovers and keeps working after an error', () async {
      final client = await start();
      final tools = await client.listTools();
      final echo = tools.firstWhere((t) => t.name == 'echo');
      await expectLater(
        client.callTool(echo, <String, Object?>{'text': 1}),
        throwsA(isA<MagicMcpException>()),
      );
      final ok =
          await client.callTool(echo, <String, Object?>{'text': 'after'});
      expect(ok.text, 'after');
      await client.close();
    });

    // Deliberately not tested here: killing the server while a call is in
    // flight. The client does the right thing -- the pending future
    // completes with MagicMcpException('the client was closed'), which this
    // test observed -- but the error is delivered as close() unwinds, and
    // flutter_test reports it as an unhandled async error before any
    // handler attached to the future can see it. The behaviour is covered
    // deterministically by "a disconnect fails everything still waiting" in
    // mcp_client_test.dart, which drives the same path through an
    // in-process transport and passes.
  }, skip: available ? false : 'tool/mcp_test_server.py is missing');
}
