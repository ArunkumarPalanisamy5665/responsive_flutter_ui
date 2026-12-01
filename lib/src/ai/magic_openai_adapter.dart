import 'dart:async';
import 'dart:convert';

import 'magic_model.dart';
import 'magic_transport.dart';

/// Talks to any server that speaks the OpenAI chat-completions shape.
///
/// That one wire format covers every local runtime worth targeting -- Ollama,
/// llama.cpp's server, LM Studio and vLLM all expose it -- as well as the
/// hosted APIs that copied it. Supporting it once is why this package needs
/// no provider-specific code to reach Qwen3-VL.
class MagicOpenAiAdapter implements MagicModelAdapter {
  MagicOpenAiAdapter({
    required this.config,
    MagicHttpTransport? transport,
    this.supportsVision = true,
    String? name,
  })  : _transport = transport ?? MagicHttpTransport.platformDefault(),
        _name = name ?? 'openai-compatible';

  final MagicModelConfig config;
  final MagicHttpTransport _transport;
  final String _name;

  @override
  final bool supportsVision;

  @override
  String get name => _name;

  Map<String, String> get _headers => <String, String>{
        'content-type': 'application/json',
        if (config.apiKey != null && config.apiKey!.isNotEmpty)
          'authorization': 'Bearer ${config.apiKey}',
        ...config.headers,
      };

  Uri _url(String path) => Uri.parse('${config.endpoint}$path');

  @override
  Future<MagicModelAvailability> probe() async {
    try {
      final res = await _transport.get(
        _url('/models'),
        _headers,
        timeout: const Duration(seconds: 5),
      );
      if (!res.ok) {
        return MagicModelAvailability(
          reachable: true,
          detail: 'the server answered HTTP ${res.statusCode} for /models',
        );
      }
      final decoded = jsonDecode(res.body);
      final data = decoded is Map ? decoded['data'] : null;
      final names = <String>[
        if (data is List)
          for (final m in data)
            if (m is Map && m['id'] is String) m['id'] as String,
      ];
      // A served model is often tagged, e.g. `qwen3-vl:8b` vs `qwen3-vl`.
      final present = names.any(
        (n) => n == config.model || n.startsWith('${config.model}:'),
      );
      return MagicModelAvailability(
        reachable: true,
        models: names..sort(),
        modelPresent: present,
        detail: present
            ? 'ready: ${config.model} is served at ${config.endpoint}'
            : names.isEmpty
                ? 'reachable, but the server lists no models'
                : '"${config.model}" is not served; available: '
                    '${names.take(8).join(', ')}',
      );
    } catch (e) {
      return MagicModelAvailability(
        reachable: false,
        detail: 'cannot reach ${config.endpoint}: $e',
      );
    }
  }

  @override
  Future<MagicModelResponse> complete(
    List<MagicModelMessage> messages, {
    MagicCancelToken? cancel,
  }) async {
    cancel?.throwIfCancelled();
    final started = DateTime.now();

    final body = jsonEncode(<String, Object?>{
      'model': config.model,
      'temperature': config.temperature,
      if (config.maxOutputTokens != null) 'max_tokens': config.maxOutputTokens,
      'stream': false,
      'messages': messages.map(_encode).toList(),
      ...config.extraBody,
    });

    final request = _transport.post(
      _url('/chat/completions'),
      _headers,
      body,
      timeout: config.timeout,
    );

    // Cancellation is cooperative: the socket is not torn down, but the
    // caller stops waiting and the result is discarded. Pretending otherwise
    // would be worse than saying so.
    final MagicHttpResponse res;
    if (cancel == null) {
      res = await request;
    } else {
      final raced = await Future.any<Object?>(<Future<Object?>>[
        request,
        cancel.whenCancelled.then((_) => _cancelSentinel),
      ]);
      if (identical(raced, _cancelSentinel)) throw MagicModelCancelled();
      res = raced! as MagicHttpResponse;
    }

    if (!res.ok) {
      throw MagicModelException(
        _errorText(res.body) ?? 'the model server refused the request',
        statusCode: res.statusCode,
      );
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(res.body);
    } on FormatException catch (e) {
      throw MagicModelException(
        'the server replied with something that is not JSON',
        cause: e,
      );
    }
    if (decoded is! Map) {
      throw MagicModelException('unexpected response shape from the server');
    }

    final choices = decoded['choices'];
    final text = choices is List && choices.isNotEmpty
        ? _contentOf(choices.first)
        : null;
    if (text == null) {
      throw MagicModelException('the model returned no content');
    }

    final usage = decoded['usage'];
    return MagicModelResponse(
      text: text,
      model: decoded['model'] is String ? decoded['model'] as String : '',
      promptTokens: usage is Map ? _asInt(usage['prompt_tokens']) : null,
      completionTokens:
          usage is Map ? _asInt(usage['completion_tokens']) : null,
      elapsed: DateTime.now().difference(started),
    );
  }

  static final Object _cancelSentinel = Object();

  static int? _asInt(Object? v) => v is int ? v : (v is num ? v.toInt() : null);

  static String? _contentOf(Object? choice) {
    if (choice is! Map) return null;
    final message = choice['message'];
    if (message is! Map) return null;
    final content = message['content'];
    if (content is String && content.trim().isNotEmpty) return content;
    // Some servers return content as a list of typed parts.
    if (content is List) {
      final buffer = StringBuffer();
      for (final part in content) {
        if (part is Map && part['text'] is String) {
          buffer.write(part['text']);
        }
      }
      return buffer.isEmpty ? null : buffer.toString();
    }
    return null;
  }

  static String? _errorText(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map) {
        final error = decoded['error'];
        if (error is Map && error['message'] is String) {
          return error['message'] as String;
        }
        if (error is String) return error;
      }
    } catch (_) {
      // Fall through: an error body is not required to be JSON.
    }
    final trimmed = body.trim();
    if (trimmed.isEmpty) return null;
    return trimmed.length > 300 ? '${trimmed.substring(0, 300)}...' : trimmed;
  }

  Map<String, Object?> _encode(MagicModelMessage m) {
    if (m.images.isEmpty) {
      return <String, Object?>{'role': m.role, 'content': m.text};
    }
    return <String, Object?>{
      'role': m.role,
      'content': <Map<String, Object?>>[
        <String, Object?>{'type': 'text', 'text': m.text},
        for (final bytes in m.images)
          <String, Object?>{
            'type': 'image_url',
            'image_url': <String, Object?>{
              'url': 'data:image/png;base64,${base64Encode(bytes)}',
            },
          },
      ],
    };
  }

  void dispose() => _transport.close();
}
