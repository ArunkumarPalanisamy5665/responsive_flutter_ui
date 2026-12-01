import '../genui/magic_ui_registry.dart';

/// Builds the instructions a model is given.
///
/// Kept in one place so the two workflows cannot drift apart, and so a host
/// that wants to tune the wording has one file to read.
class MagicUiPrompt {
  const MagicUiPrompt._();

  /// The rules both workflows share.
  static String system(MagicUiRegistry registry) => '''
You design user interfaces for a Flutter application. You answer with a
single JSON object and nothing else: no prose, no explanation, no markdown
fence.

The JSON describes a tree. Every node has this shape:

  {"type": "<component>", "id": "<optional>", "properties": {...},
   "children": [...]}

Only these components exist. Using any other name produces a visible
"unsupported" box in the running app, so do not invent components:

${registry.describe()}
Rules:
- The root node must be a container, normally "Column" or "Container".
- "children" is only meaningful on a container.
- Put real, specific text in "text", "label" and "title". Do not write
  placeholder words like "Lorem ipsum", "TODO" or "Your text here".
- Do not invent numbers that look like live data unless the request asks
  for sample content. When a value must come from the application, bind it
  with \${path} syntax and leave the data to the host.
- Prefer "Grid" over a "Row" of cards: it reflows on small screens.
- Do not set fixed widths or heights unless the request demands them. The
  renderer is responsive and fixed sizes break that.
- Use "Stat" for a single metric, not a hand-built Card of Texts.
''';

  /// The task sentence for a text-described screen.
  static String fromDescription(String description) => '''
Design this screen:

$description

Answer with the JSON object only.''';

  /// The task sentence for a screenshot.
  ///
  /// The wording matters: a vision model asked to "copy" an image will
  /// happily transcribe values it half-read. Asking it to describe structure
  /// and mark unknown content is what keeps invented data out of the tree.
  static String fromScreenshot({String? notes}) => '''
The image is a screenshot of an existing screen. Reproduce its STRUCTURE as
the JSON tree: the arrangement of regions, which are cards, which are lists,
what the headings and labels say.

Read text from the image rather than guessing it. If a piece of text is too
small or blurred to read, use the \${...} binding syntax instead of inventing
words. Metric values that are clearly application data should be bound, not
copied, unless the caller asked for a static mock.

Ignore the operating-system status bar and any browser chrome.
${notes == null || notes.isEmpty ? '' : '\nAdditional notes: $notes\n'}
Answer with the JSON object only.''';

  /// Asks the model to fix a tree that did not validate.
  static String repair(List<String> problems, String previous) => '''
The JSON you returned had these problems:

${problems.map((p) => '- $p').join('\n')}

Here is what you returned:

$previous

Return a corrected JSON object. Keep everything that was already right.
Answer with the JSON object only.''';

  /// Asks for a change to an existing tree.
  static String refine(String instruction, String current) => '''
Here is the current screen:

$current

Apply this change:

$instruction

Return the complete updated JSON object, not a patch.
Answer with the JSON object only.''';
}
