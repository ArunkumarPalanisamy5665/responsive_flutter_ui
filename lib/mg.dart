/// Short developer-friendly entrypoint for `magic_adaptive_ui`.
///
/// Exposes all `MG*` component aliases, `MGPopup`, and context-free `num`
/// sizing getters (`0.30.w`, `20.hp`, `16.sp`, `12.r`, `16.gap`).
library;

export 'magic_adaptive_ui.dart' hide MagicNumExtensions;
export 'src/extensions/mg_num_extensions.dart';
