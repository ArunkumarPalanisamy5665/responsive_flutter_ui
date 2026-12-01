# AI models

The layout engine does not need a model. Everything in this document is
optional, and nothing above it imports anything below it: an app that never
constructs an adapter pays nothing for this layer and ships no AI code paths.

## What is verified, and what is not

Be clear about this before you rely on it.

| | Status |
|---|---|
| The adapter, prompt, validation and repair loop | **Tested**, against a fake server that reproduces the wire format and its failure modes (`test/ai/model_adapter_test.dart`) |
| The dynamic renderer | **Tested**, including malformed input, unknown components and builders that throw |
| End-to-end generation with a real Qwen3-VL | **Not verified.** No local runtime was installed on the machine this was built on, so no real model has ever answered one of these prompts |
| Screenshot → UI quality with a real vision model | **Not measured.** The offline Python pipeline (`tool/`) is the measured path; this one is not |

The example app's **Mock** backend exists so every control can be exercised
with nothing installed. It is labelled as a mock everywhere it appears. It
does not simulate a model's judgement and is not evidence that a real model
produces good output.

## Running the lab

The example contains a development harness for everything on this page:
generate from a bundled reference screenshot or from a prompt, refine the
result, preview it at four viewports or a custom size, and inspect the tree,
the issues, captured framework errors and the generation history. The
comparison numbers it shows are computed from the two images on screen.

The example project ships without platform scaffolding, because its job is
to be rendered by `flutter test` rather than run on a device. Add the
platform you want once:

```bash
cd example
flutter create . --platforms=macos        # or windows, linux, web, ios, android
flutter run -t lib/main_lab.dart
```

It is a separate entry point from `lib/main.dart` on purpose: the showcase
app is what `test/screenshots_test.dart` renders to produce the 16 reference
screenshots the benchmark measures against, so anything added to it changes
those references and invalidates every comparison against the baseline.

The lab starts on the **Mock** backend and works with nothing installed.
Switch it to **Local model** to point it at a real server.

## Running a model locally

Any server that speaks the OpenAI chat-completions shape works. That covers
Ollama, llama.cpp's server, LM Studio and vLLM.

```bash
# Ollama, which is the configuration this package is designed against.
ollama pull qwen3-vl:8b
ollama serve
```

Nothing in this package downloads a model. You install the runtime and pull
the weights yourself, and you decide which model to run.

```dart
final adapter = MagicOpenAiAdapter(
  config: MagicModelConfig.ollama(model: 'qwen3-vl:8b'),
);

final availability = await adapter.probe();
if (!availability.usable) {
  print(availability.detail); // says exactly what is wrong
}
```

`probe()` lists what the server actually serves and names it when the model
you asked for is missing, instead of failing later with a server error.

## Generating

```dart
final generator = MagicUiGenerator(adapter: adapter);

final result = await generator.fromDescription(
  'A modern e-commerce dashboard with a product grid, search and filters.',
);

if (result.succeeded) {
  render(result.document);
} else {
  print(result.error);
  for (final attempt in result.attempts) {
    print(attempt.raw); // exactly what the model returned
  }
}
```

From a screenshot:

```dart
final result = await generator.fromScreenshot(pngBytes);
```

Refining an existing tree:

```dart
await generator.refine(result.document.root!, 'Add a conversion stat.');
```

### The repair loop

A model that invents a component or returns slightly broken JSON gets told
precisely what was wrong and asked once more — at most `maxRepairAttempts`
times, two by default. A model that cannot produce valid JSON in three tries
is misconfigured, and each retry costs a full round trip.

A usable earlier answer is never lost to a worse repair: the best tree seen
is the one returned.

## Cancellation, timeouts and cost

```dart
final token = MagicCancelToken();
final future = generator.fromDescription('...', cancel: token);
token.cancel();
```

Cancellation is cooperative. The caller stops waiting and the result is
discarded; the socket is not torn down. Saying so is better than implying an
abort that does not happen.

`MagicModelResponse` carries `promptTokens` and `completionTokens` when the
server reports them, and `null` when it does not. They are never estimated.

## Secrets

No key is stored in package source, and `MagicModelConfig.toString()` never
includes one. A local runtime normally needs no credential at all. If you
use a hosted endpoint, read the key from your own secure storage and pass it
as `apiKey`.

## The web

This package has no dependencies, which means no HTTP client on the web,
where `dart:io` does not exist. Supply a transport:

```dart
class HttpTransport implements MagicHttpTransport {
  final _client = http.Client();

  @override
  Future<MagicHttpResponse> post(Uri url, Map<String, String> headers,
      String body, {required Duration timeout}) async {
    final r = await _client.post(url, headers: headers, body: body)
        .timeout(timeout);
    return MagicHttpResponse(r.statusCode, r.body);
  }

  @override
  Future<MagicHttpResponse> get(Uri url, Map<String, String> headers,
      {required Duration timeout}) async {
    final r = await _client.get(url, headers: headers).timeout(timeout);
    return MagicHttpResponse(r.statusCode, r.body);
  }

  @override
  void close() => _client.close();
}

MagicOpenAiAdapter(config: config, transport: HttpTransport());
```

On Android, iOS, Linux, macOS and Windows the default `dart:io` transport is
used and you need none of this.

## Another provider

Implement `MagicModelAdapter`. Nothing above the interface knows which
provider is behind it — Qwen3-VL through Ollama is a configuration, not an
assumption.

```dart
class MyAdapter implements MagicModelAdapter {
  @override
  String get name => 'my-provider';
  @override
  bool get supportsVision => true;
  @override
  Future<MagicModelAvailability> probe() async { /* ... */ }
  @override
  Future<MagicModelResponse> complete(
      List<MagicModelMessage> messages, {MagicCancelToken? cancel}) async {
    /* ... */
  }
}
```

## MCP

`MagicMcpClient` is a minimal MCP client: connect, list tools, call one. It
is an optional module and the layout engine does not import it.

Every tool call goes through an authorizer that you provide. There is no
bypass and no "trusted server" flag:

```dart
final client = MagicMcpClient(
  transport: myStdioTransport,
  authorize: (tool, arguments) async {
    return await askTheUser(tool, arguments)
        ? MagicMcpDecision.allow
        : MagicMcpDecision.deny;
  },
);
```

A model that can be steered by the content it reads can ask for any tool
with any arguments, so the host decides every time. A server may mark a tool
`readOnlyHint`; that is a hint from an untrusted source, so it is used to
decide what to show and never to relax a check.

You supply the transport (stdio to a local process, a WebSocket, HTTP).
`magicMcpDecodeLines` frames newline-delimited JSON for the stdio case and
survives a server that writes a log line to stdout.

**Not verified:** no MCP server has been connected to this client. The
protocol handling, pagination bound, timeout and authorization path are unit
tested against a fake transport; interoperability with a real server is not
proven.
