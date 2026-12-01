/// Short developer-friendly entrypoint for `magic_adaptive_ui`.
///
/// Exposes all `MG*` component aliases, `MGPopup`, and context-free `num`
/// sizing getters (`0.30.vw`, `20.hp`, `12.w`, `16.f`, `12.r`, `24.pt`, `16.gap`).
library;

export 'magic_adaptive_ui.dart' hide MagicNumExtensions;
export 'src/extensions/mg_num_extensions.dart';
