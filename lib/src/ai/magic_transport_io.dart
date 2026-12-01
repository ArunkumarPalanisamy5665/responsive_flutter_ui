import 'dart:convert';
import 'dart:io';

import 'magic_transport.dart';

/// `dart:io` transport. Available on Android, iOS, Linux, macOS and Windows.
class MagicIoTransport implements MagicHttpTransport {
  MagicIoTransport();

  HttpClient? _client;

  HttpClient get _http => _client ??= HttpClient();

  @override
  Future<MagicHttpResponse> post(
    Uri url,
    Map<String, String> headers,
    String body, {
    required Duration timeout,
  }) =>
      _send('POST', url, headers, body, timeout);

  @override
  Future<MagicHttpResponse> get(
    Uri url,
    Map<String, String> headers, {
    required Duration timeout,
  }) =>
      _send('GET', url, headers, null, timeout);

  Future<MagicHttpResponse> _send(
    String method,
    Uri url,
    Map<String, String> headers,
    String? body,
    Duration timeout,
  ) async {
    _http.connectionTimeout = timeout;
    final request = await _http.openUrl(method, url).timeout(timeout);
    headers.forEach(request.headers.set);
    if (body != null) {
      final bytes = utf8.encode(body);
      request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      request.contentLength = bytes.length;
      request.add(bytes);
    }
    final response = await request.close().timeout(timeout);
    final text = await response
        .transform(const Utf8Decoder(allowMalformed: true))
        .join()
        .timeout(timeout);
    return MagicHttpResponse(response.statusCode, text);
  }

  @override
  void close() {
    _client?.close(force: true);
    _client = null;
  }
}

MagicHttpTransport createTransport() => MagicIoTransport();
