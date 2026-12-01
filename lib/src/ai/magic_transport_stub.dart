import 'magic_transport.dart';

/// Web has no `dart:io`, and this package takes no HTTP dependency.
///
/// The host passes its own transport instead:
///
/// ```dart
/// class HttpTransport implements MagicHttpTransport { /* package:http */ }
/// MagicOpenAiAdapter(config: cfg, transport: HttpTransport());
/// ```
MagicHttpTransport createTransport() => throw UnsupportedError(
      'magic_adaptive_ui has no built-in HTTP transport on the web, because '
      'the package deliberately has no dependencies. Pass a transport to the '
      'adapter: MagicOpenAiAdapter(config: ..., transport: yourTransport). '
      'See doc/ai-models.md.',
    );
