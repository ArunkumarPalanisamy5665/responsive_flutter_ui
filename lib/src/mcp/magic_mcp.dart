import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

/// A tool an MCP server offers.
@immutable
class MagicMcpTool {
  const MagicMcpTool({
    required this.name,
    this.description = '',
    this.inputSchema = const <String, Object?>{},
    this.annotations = const <String, Object?>{},
  });

  final String name;
  final String description;
  final Map<String, Object?> inputSchema;
  final Map<String, Object?> annotations;

  /// A server may mark a tool as read-only. It is a hint from an untrusted
  /// source, so it is used to relax nothing -- only to decide what to show.
  bool get readOnlyHint => annotations['readOnlyHint'] == true;

  static MagicMcpTool? fromJson(Object? raw) {
    if (raw is! Map || raw['name'] is! String) return null;
    return MagicMcpTool(
      name: raw['name'] as String,
      description:
          raw['description'] is String ? raw['description'] as String : '',
      inputSchema: raw['inputSchema'] is Map
          ? (raw['inputSchema'] as Map).cast<String, Object?>()
          : const <String, Object?>{},
      annotations: raw['annotations'] is Map
          ? (raw['annotations'] as Map).cast<String, Object?>()
          : const <String, Object?>{},
    );
  }
}

/// What a tool returned.
@immutable
class MagicMcpToolResult {
  const MagicMcpToolResult({
    required this.content,
    this.isError = false,
    this.structured,
  });

  /// The text blocks the tool produced, flattened.
  final List<String> content;
  final bool isError;
  final Map<String, Object?>? structured;

  String get text => content.join('\n');
}

/// Raised for a protocol or transport failure.
class MagicMcpException implements Exception {
  MagicMcpException(this.message, {this.code});

  final String message;
  final int? code;

  @override
  String toString() =>
      'MagicMcpException: $message${code == null ? '' : ' (code $code)'}';
}

/// The decision a host makes before a tool runs.
enum MagicMcpDecision {
  /// Run it.
  allow,

  /// Refuse, and tell the model why.
  deny,
}

/// Asked before every single tool call.
///
/// There is no default that runs tools unattended, and no "trusted server"
/// flag. A model that can be steered by the content it reads can ask for any
/// tool with any arguments, so the host decides every time. Returning
/// [MagicMcpDecision.allow] from a function that always allows is a choice a
/// host can make explicitly; it is not something this package does for it.
typedef MagicMcpAuthorizer = FutureOr<MagicMcpDecision> Function(
  MagicMcpTool tool,
  Map<String, Object?> arguments,
);

/// How JSON-RPC frames reach a server.
///
/// Implemented by the host. Keeping it abstract is what lets the same client
/// work over stdio to a local process, over a WebSocket, or over HTTP,
/// without this package taking a dependency on any of them.
abstract class MagicMcpTransport {
  /// Frames arriving from the server, one decoded JSON object per event.
  Stream<Map<String, Object?>> get incoming;

  /// Sends one frame.
  Future<void> send(Map<String, Object?> frame);

  Future<void> close();
}

/// A minimal MCP client: connect, list tools, call one, disconnect.
///
/// This is an optional module. Nothing in the responsive layout engine
/// imports it, and an app that never constructs one pays nothing for it.
class MagicMcpClient {
  MagicMcpClient({
    required this.transport,
    required this.authorize,
    this.clientName = 'magic_adaptive_ui',
    this.clientVersion = '1.0.0',
    this.requestTimeout = const Duration(seconds: 30),
  });

  final MagicMcpTransport transport;

  /// Consulted before every tool call. Required: there is no bypass.
  final MagicMcpAuthorizer authorize;

  final String clientName;
  final String clientVersion;
  final Duration requestTimeout;

  static const String protocolVersion = '2025-06-18';

  final Map<int, Completer<Map<String, Object?>>> _pending =
      <int, Completer<Map<String, Object?>>>{};
  StreamSubscription<Map<String, Object?>>? _subscription;
  int _nextId = 1;
  bool _initialised = false;
  bool _closed = false;

  Map<String, Object?>? _serverInfo;
  Map<String, Object?>? get serverInfo => _serverInfo;

  bool get isConnected => _initialised && !_closed;

  /// Performs the MCP handshake. Safe to call once.
  Future<void> connect() async {
    if (_initialised) return;
    _subscription = transport.incoming.listen(
      _onFrame,
      onError: _failAll,
      onDone: () => _failAll(MagicMcpException('the server disconnected')),
    );

    final result = await _request('initialize', <String, Object?>{
      'protocolVersion': protocolVersion,
      'capabilities': <String, Object?>{},
      'clientInfo': <String, Object?>{
        'name': clientName,
        'version': clientVersion,
      },
    });
    _serverInfo = result['serverInfo'] is Map
        ? (result['serverInfo'] as Map).cast<String, Object?>()
        : null;
    _initialised = true;
    await transport.send(<String, Object?>{
      'jsonrpc': '2.0',
      'method': 'notifications/initialized',
    });
  }

  /// Lists the tools the server offers, following pagination.
  Future<List<MagicMcpTool>> listTools() async {
    _requireConnected();
    final tools = <MagicMcpTool>[];
    String? cursor;
    // Bounded: a server that returns a cursor forever must not hang the app.
    for (var page = 0; page < 50; page++) {
      final result = await _request('tools/list', <String, Object?>{
        if (cursor != null) 'cursor': cursor,
      });
      final list = result['tools'];
      if (list is List) {
        for (final raw in list) {
          final tool = MagicMcpTool.fromJson(raw);
          if (tool != null) tools.add(tool);
        }
      }
      final next = result['nextCursor'];
      if (next is! String || next.isEmpty) break;
      cursor = next;
    }
    return tools;
  }

  /// Calls [tool], but only after [authorize] says so.
  Future<MagicMcpToolResult> callTool(
    MagicMcpTool tool,
    Map<String, Object?> arguments, {
    Duration? timeout,
  }) async {
    _requireConnected();
    final decision = await authorize(tool, arguments);
    if (decision == MagicMcpDecision.deny) {
      throw MagicMcpException('"${tool.name}" was not authorised by the host');
    }

    final result = await _request(
      'tools/call',
      <String, Object?>{'name': tool.name, 'arguments': arguments},
      timeout: timeout,
    );

    final content = <String>[];
    final raw = result['content'];
    if (raw is List) {
      for (final block in raw) {
        if (block is Map &&
            block['type'] == 'text' &&
            block['text'] is String) {
          content.add(block['text'] as String);
        } else if (block is Map && block['type'] is String) {
          content.add('[${block['type']} content]');
        }
      }
    }
    return MagicMcpToolResult(
      content: content,
      isError: result['isError'] == true,
      structured: result['structuredContent'] is Map
          ? (result['structuredContent'] as Map).cast<String, Object?>()
          : null,
    );
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _subscription?.cancel();
    _failAll(MagicMcpException('the client was closed'));
    await transport.close();
  }

  void _requireConnected() {
    if (_closed) throw MagicMcpException('the client is closed');
    if (!_initialised) throw MagicMcpException('connect() has not run yet');
  }

  Future<Map<String, Object?>> _request(
    String method,
    Map<String, Object?> params, {
    Duration? timeout,
  }) async {
    final id = _nextId++;
    final completer = Completer<Map<String, Object?>>();
    _pending[id] = completer;
    try {
      await transport.send(<String, Object?>{
        'jsonrpc': '2.0',
        'id': id,
        'method': method,
        'params': params,
      });
    } catch (e) {
      _pending.remove(id);
      throw MagicMcpException('could not send "$method": $e');
    }
    return completer.future.timeout(
      timeout ?? requestTimeout,
      onTimeout: () {
        _pending.remove(id);
        throw MagicMcpException('"$method" timed out');
      },
    );
  }

  void _onFrame(Map<String, Object?> frame) {
    final id = frame['id'];
    if (id is! int) return; // A notification; nothing is waiting on it.
    final completer = _pending.remove(id);
    if (completer == null || completer.isCompleted) return;

    final error = frame['error'];
    if (error is Map) {
      completer.completeError(MagicMcpException(
        error['message'] is String
            ? error['message'] as String
            : 'the server returned an error',
        code: error['code'] is int ? error['code'] as int : null,
      ));
      return;
    }
    final result = frame['result'];
    completer.complete(
      result is Map ? result.cast<String, Object?>() : <String, Object?>{},
    );
  }

  void _failAll(Object error) {
    final waiting = List<Completer<Map<String, Object?>>>.of(_pending.values);
    _pending.clear();
    for (final c in waiting) {
      if (!c.isCompleted) c.completeError(error);
    }
  }
}

/// Frames a byte stream of newline-delimited JSON into decoded maps.
///
/// Useful for a stdio transport, which is how most MCP servers run.
Stream<Map<String, Object?>> magicMcpDecodeLines(Stream<String> lines) async* {
  await for (final line in lines) {
    final trimmed = line.trim();
    if (trimmed.isEmpty) continue;
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is Map) yield decoded.cast<String, Object?>();
    } catch (_) {
      // A server that writes a log line to stdout must not kill the stream.
      continue;
    }
  }
}
