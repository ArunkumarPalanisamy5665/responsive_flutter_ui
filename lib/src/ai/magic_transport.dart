import 'dart:async';

import 'package:flutter/foundation.dart';

import 'magic_transport_stub.dart'
    if (dart.library.io) 'magic_transport_io.dart' as impl;

/// A single HTTP response, reduced to what an adapter needs.
@immutable
class MagicHttpResponse {
  const MagicHttpResponse(this.statusCode, this.body);

  final int statusCode;
  final String body;

  bool get ok => statusCode >= 200 && statusCode < 300;
}

/// How this package talks to a model server.
///
/// It exists so the package can stay dependency-free. On every platform with
/// `dart:io` the default implementation uses `HttpClient` and needs nothing
/// installed. On the web there is no `dart:io`, so the host supplies a
/// transport of its own -- a five-line wrapper over `package:http` -- rather
/// than this package taking that dependency on behalf of every user who
/// never touches the AI layer.
abstract class MagicHttpTransport {
  Future<MagicHttpResponse> post(
    Uri url,
    Map<String, String> headers,
    String body, {
    required Duration timeout,
  });

  Future<MagicHttpResponse> get(
    Uri url,
    Map<String, String> headers, {
    required Duration timeout,
  });

  /// Releases any underlying client.
  void close() {}

  /// The default for the current platform.
  ///
  /// Throws [UnsupportedError] on the web, with a message saying exactly
  /// what to pass instead.
  static MagicHttpTransport platformDefault() => impl.createTransport();
}
