# Dynamic UI

`magic_adaptive_ui` can build a screen from data rather than from Dart. A UI
description is JSON; a registry decides which components that JSON may name;
a renderer turns it into the same responsive widgets you would have written
by hand.

This exists so a model can produce a screen. It is equally useful without
one: a server-driven screen, a remote-configured dashboard, or a layout
stored in a database all use the same path.

## Relationship to A2UI

The node shape here — `type`, `properties`, `children` — is deliberately
close to the [A2UI](https://a2ui.org) family of generative-UI protocols, so
that anyone who knows one can read the other.

**This is not an A2UI client, and this package makes no A2UI compliance
claim.** No interoperability test has been run against an A2UI server. The
official Dart packages (`a2ui_core`, `a2ui_flutter`, Apache-2.0, published by
`labs.flutter.dev`) are the right choice if you need the real protocol:
surfaces, data-model deltas, RPC and schema validation against the published
spec. They were evaluated for this package and not adopted, because
`a2ui_core` brings six transitive dependencies and this package has none.
Nothing from them was copied.

## The shape of a description

```json
{
  "type": "Column",
  "properties": {"gap": 16},
  "children": [
    {"type": "Text", "properties": {"text": "Overview", "role": "headlineSmall"}},
    {"type": "Grid", "properties": {"minItemWidth": 180}, "children": [
      {"type": "Stat", "properties": {"label": "Revenue", "value": "${metrics/revenue}"}}
    ]}
  ]
}
```

Every node has a `type`. `id` is optional and is reported back with events.
`properties` is a flat map. `children` only means anything on a container.

An envelope with a `root` key is accepted too, and so is a reply wrapped in
a ```` ```json ```` fence — because that is what chat models actually send.

## Rendering one

```dart
final document = MagicUiDocument.parse(jsonString);
final data = MagicUiDataModel({'metrics': {'revenue': r'$48,260'}});

MagicUiView(
  document: document,
  registry: magicUiCatalog(),
  data: data,
  onEvent: (event) => handle(event),
  onIssues: (issues) => log(issues),
);
```

## Nothing fails silently

Bad input never throws and never produces a blank screen:

| Input | What happens |
|---|---|
| Invalid JSON | `document.isUsable` is false, with the parse error in `issues` |
| A child with no `type` | That child is dropped; its siblings render; one error is reported |
| An unknown component | A visible "Unsupported: X" box, plus an issue |
| A component builder that throws | That node becomes a placeholder; the rest of the screen survives |
| Nesting past 64 levels | Cut off with an explicit issue, rather than a stack overflow |
| An unknown icon name | A neutral icon **and a warning** — never a quiet substitution |

`onIssues` fires after each frame with everything that went wrong in it.

## Data binding

`${path}` reads from the `MagicUiDataModel`. Paths are slash-separated:
`user/name`, `rows/0/id`.

- `"Hello ${user/name}"` interpolates into the string.
- `"${rows}"` — a reference that is the whole string — returns the value with
  its type intact, so a list stays a list.
- An unknown path resolves to empty rather than printing the literal text.

Inputs write back. A `TextField` whose `value` is `${form/email}` writes to
`form/email` as the user types, then raises its event, so a host that reads
the data model in the handler already sees the new value.

## Components

| Component | Container | Notes |
|---|---|---|
| `Column` | yes | `gap`, `crossAxisAlignment` |
| `Row` | yes | A `SmartFlex`: becomes a column when space runs out |
| `Grid` | yes | A `SmartGrid`: column count follows width, `balanceRows` on by default |
| `Container` | yes | `AdaptiveContainer`; clamps to a readable width |
| `List` | yes | `divided` inserts separators |
| `Panel` | yes | Titled surface, optional action |
| `Card` | yes | Untitled surface |
| `Stat` | no | `label`, `value`, `delta`, `deltaTone`, `icon` |
| `EmptyState` | no | `title`, `message`, `icon` |
| `Text` | no | `role` picks the type-scale slot; scales with the viewport |
| `Badge` | no | `label`, `tone` |
| `Icon` | no | `name` from the icon table |
| `Image` | no | `url`; a labelled placeholder on failure |
| `Divider`, `Gap`, `Progress` | no | |
| `Button` | no | `variant`: filled, outlined, text |
| `TextField`, `CheckBox`, `Switch`, `Slider`, `ChoicePicker` | no | Bind `value`; raise `onChanged` |

Icon names are a fixed table (`magicUiIconNames`), not a reflective lookup:
tree shaking removes icons no code names, so a dynamic lookup would either
break in release builds or drag the whole icon font into every app.

## Adding your own

```dart
final registry = magicUiCatalog().extendedWith([
  MagicUiComponent(
    name: 'Sparkline',
    description: 'A small trend line.',
    properties: {'points': 'list of numbers'},
    builder: (context, ui) => Sparkline(points: ui.list('points') ?? const []),
  ),
]);
```

`extendedWith` returns a copy; the original is untouched.

A registry is closed by design. A description can only name components the
host registered, so nothing in a UI description can reach code the host did
not already decide to expose.

## Events

```dart
onEvent: (MagicUiEvent e) {
  // e.name is the action name from the description, e.g. "submit"
  // e.nodeId is the node's "id", when it declared one
  // e.value is the component's current value, for inputs
}
```
