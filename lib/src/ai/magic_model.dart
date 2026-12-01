import 'dart:async';
import 'package:flutter/foundation.dart';

/// Where a model lives and how to reach it.
///
/// No secret is ever stored in package source. [apiKey] is supplied by the
/// host at runtime -- from an environment variable, a secure store, or not
/// at all, which is the normal case for a local runtime.
@immutable
class MagicModelConfig {
  const MagicModelConfig({
    required this.endpoint,
    required this.model,
    this.apiKey,
    this.timeout = const Duration(seconds: 120),
    this.temperature = 0.2,
    this.maxOutputTokens,
    this.headers = const <String, String>{},
    this.extraBody = const <String, Object?>{},
  });

  /// Base URL of an OpenAI-compatible server, without a trailing slash.
  ///
  /// Ollama is `http://localhost:11434/v1`, llama.cpp's server and LM Studio
  /// are `http://localhost:8080/v1` and `http://localhost:1234/v1`, vLLM is
  /// whatever it was started with.
  final String endpoint;

  /// The model name the server knows, e.g. `qwen3-vl:8b`.
  final String model;

  /// Omitted for a local runtime, which usually wants no credential at all.
  final String? apiKey;

  final Duration timeout;
  final double temperature;
  final int? maxOutputTokens;
  final Map<String, String> headers;

  /// Extra top-level fields merged into the request body.
  ///
  /// Servers that follow the OpenAI shape still add options of their own, and
  /// some of them matter. A reasoning model asked for JSON will narrate its
  /// thinking first unless told not to; on Ollama that is
  /// `{'chat_template_kwargs': {'thinking': false}}`. Passing such options
  /// through keeps the adapter provider-neutral instead of growing a flag
  /// for each runtime.
  final Map<String, Object?> extraBody;

  /// A local vision model served by Ollama.
  ///
  /// Two have been exercised end to end against this package, with very
  /// different results on an 8 GB machine:
  ///
  /// * `qwen2.5vl:3b` answers in tens of seconds and is the default here.
  /// * `qwen3-vl:4b` is a reasoning model. On the same machine a single
  ///   screen-sized prompt ran for 452 seconds and returned an empty
  ///   `content`, having spent the whole budget on thinking tokens.
  ///   `chat_template_kwargs: {'thinking': false}` suppresses that on a
  ///   trivial prompt but not on a real one. It is still supported -- pass
  ///   the name -- but expect to need more RAM and patience.
  ///
  /// Neither is privileged by the code: the model is a string, and any
  /// OpenAI-compatible server will do.
  factory MagicModelConfig.ollama({
    String model = 'qwen2.5vl:3b',
    String host = 'http://localhost:11434',
    Duration timeout = const Duration(seconds: 120),
  }) =>
      MagicModelConfig(
        endpoint: '$host/v1',
        model: model,
        timeout: timeout,
        // Asks a reasoning model not to narrate. Measured: this works on a
        // short prompt and does not reliably work on a long one, so it is a
        // best effort rather than a guarantee. A model without a thinking
        // mode ignores it harmlessly.
        extraBody: const <String, Object?>{
          'chat_template_kwargs': <String, Object?>{'thinking': false},
        },
      );

  MagicModelConfig copyWith({
    String? endpoint,
    String? model,
    String? apiKey,
    Duration? timeout,
    double? temperature,
    int? maxOutputTokens,
    Map<String, String>? headers,
    Map<String, Object?>? extraBody,
  }) =>
      MagicModelConfig(
        endpoint: endpoint ?? this.endpoint,
        model: model ?? this.model,
        apiKey: apiKey ?? this.apiKey,
        timeout: timeout ?? this.timeout,
        temperature: temperature ?? this.temperature,
        maxOutputTokens: maxOutputTokens ?? this.maxOutputTokens,
        headers: headers ?? this.headers,
        extraBody: extraBody ?? this.extraBody,
      );

  /// Never includes [apiKey]: this is what gets logged.
  @override
  String toString() => 'MagicModelConfig($model at $endpoint)';
}

/// One turn of a conversation with a model.
@immutable
class MagicModelMessage {
  const MagicModelMessage({
    required this.role,
    required this.text,
    this.images = const <Uint8List>[],
  });

  const MagicModelMessage.system(this.text)
      : role = 'system',
        images = const <Uint8List>[];

  const MagicModelMessage.user(this.text, {this.images = const <Uint8List>[]})
      : role = 'user';

  /// `system`, `user` or `assistant`.
  final String role;
  final String text;

  /// PNG bytes sent alongside the text, for a vision model.
  final List<Uint8List> images;
}

/// What a model returned, plus whatever the server said it cost.
@immutable
class MagicModelResponse {
  const MagicModelResponse({
    required this.text,
    this.promptTokens,
    this.completionTokens,
    this.elapsed = Duration.zero,
    this.model = '',
  });

  final String text;

  /// Null when the server did not report usage; never guessed.
  final int? promptTokens;
  final int? completionTokens;

  final Duration elapsed;
  final String model;

  int? get totalTokens => promptTokens == null || completionTokens == null
      ? null
      : promptTokens! + completionTokens!;
}

/// Raised when a model cannot be reached or refuses the request.
class MagicModelException implements Exception {
  MagicModelException(this.message, {this.statusCode, this.cause});

  final String message;
  final int? statusCode;
  final Object? cause;

  @override
  String toString() => 'MagicModelException: $message'
      '${statusCode == null ? '' : ' (HTTP $statusCode)'}';
}

/// Why a model is not usable right now.
@immutable
class MagicModelAvailability {
  const MagicModelAvailability({
    required this.reachable,
    required this.detail,
    this.models = const <String>[],
    this.modelPresent = false,
  });

  /// Whether the endpoint answered at all.
  final bool reachable;

  /// Human-readable explanation, shown in the example app's status panel.
  final String detail;

  /// Model names the server reported, when it can list them.
  final List<String> models;

  /// Whether the configured model was among them.
  final bool modelPresent;

  bool get usable => reachable && modelPresent;
}

/// The contract every model integration implements.
///
/// Nothing above this interface knows which provider is in use, which is the
/// point: Qwen3-VL through Ollama is the configuration this package targets,
/// but it is a configuration, not an assumption.
abstract class MagicModelAdapter {
  /// A short name for logs and the example app.
  String get name;

  /// Whether this adapter can accept images.
  bool get supportsVision;

  /// Checks the endpoint without generating anything.
  Future<MagicModelAvailability> probe();

  /// Runs a completion. Honours [cancel] if the caller provides one.
  Future<MagicModelResponse> complete(
    List<MagicModelMessage> messages, {
    MagicCancelToken? cancel,
  });
}

/// Cooperative cancellation for a long generation.
class MagicCancelToken {
  final Completer<void> _completer = Completer<void>();
  bool _cancelled = false;

  bool get isCancelled => _cancelled;

  /// Completes when [cancel] is called; never completes otherwise.
  Future<void> get whenCancelled => _completer.future;

  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    if (!_completer.isCompleted) _completer.complete();
  }

  /// Throws if cancellation has already been requested.
  void throwIfCancelled() {
    if (_cancelled) throw MagicModelCancelled();
  }
}

/// Thrown when work stops because the caller asked it to.
class MagicModelCancelled implements Exception {
  @override
  String toString() => 'the request was cancelled';
}
