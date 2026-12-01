import 'package:flutter/widgets.dart';

import 'magic_ui_data.dart';
import 'magic_ui_node.dart';

/// An event raised by a rendered component.
@immutable
class MagicUiEvent {
  const MagicUiEvent({
    required this.name,
    required this.nodeId,
    required this.nodeType,
    this.value,
    this.arguments = const <String, Object?>{},
  });

  /// The action name the description asked for, e.g. `submit`.
  final String name;

  /// The `id` of the node that raised it, when it declared one.
  final String? nodeId;
  final String nodeType;

  /// The component's current value, for inputs.
  final Object? value;
  final Map<String, Object?> arguments;

  @override
  String toString() =>
      'MagicUiEvent($name from ${nodeId ?? nodeType}, value: $value)';
}

typedef MagicUiEventHandler = void Function(MagicUiEvent event);

/// Everything a builder needs to turn one node into a widget.
class MagicUiContext {
  MagicUiContext({
    required this.node,
    required this.data,
    required this.issues,
    required this.path,
    required MagicUiEventHandler? onEvent,
    required Widget Function(MagicUiNode child, String path) buildChild,
  })  : _onEvent = onEvent,
        _buildChild = buildChild;

  final MagicUiNode node;
  final MagicUiDataModel? data;
  final List<MagicUiIssue> issues;

  /// This node's position in the tree, for error messages.
  final String path;

  final MagicUiEventHandler? _onEvent;
  final Widget Function(MagicUiNode child, String path) _buildChild;

  /// Builds the child at [index], giving it a path of its own.
  Widget child(int index) =>
      _buildChild(node.children[index], '$path/${node.type}[$index]');

  /// Builds every child.
  List<Widget> get children => <Widget>[
        for (var i = 0; i < node.children.length; i++) child(i),
      ];

  /// Reads a property, resolving any `${path}` binding against the data model.
  Object? raw(String key) => MagicUiBinding.resolve(node.properties[key], data);

  String? string(String key) {
    final v = raw(key);
    if (v == null) return null;
    if (v is String) return v;
    return v.toString();
  }

  double? number(String key, {double? min, double? max}) {
    final v = raw(key);
    double? parsed;
    if (v is num) {
      parsed = v.toDouble();
    } else if (v is String) {
      parsed = double.tryParse(v);
    } else if (v != null) {
      warn('"$key" should be a number, found ${v.runtimeType}');
      return null;
    }
    if (parsed == null) {
      if (v != null) warn('"$key" is not a valid number: "$v"');
      return null;
    }
    if (!parsed.isFinite) {
      warn('"$key" must be a finite number, found $parsed');
      return null;
    }
    if ((min != null && parsed < min) || (max != null && parsed > max)) {
      warn('"$key" ($parsed) is out of range [$min, $max]');
      return parsed
          .clamp(
            min ?? double.negativeInfinity,
            max ?? double.infinity,
          )
          .toDouble();
    }
    return parsed;
  }

  bool? boolean(String key) {
    final v = raw(key);
    if (v is bool) return v;
    if (v is String) {
      if (v == 'true') return true;
      if (v == 'false') return false;
    }
    if (v != null) {
      warn('"$key" should be a boolean, found ${v.runtimeType}');
    }
    return null;
  }

  List<Object?>? list(String key) {
    final v = raw(key);
    if (v is List) return v;
    if (v != null) {
      warn('"$key" should be a list, found ${v.runtimeType}');
    }
    return null;
  }

  /// The data-model path a writable property points at, if it is a binding.
  String? bindingPath(String key) {
    final v = node.properties[key];
    if (v is! String) return null;
    final m = RegExp(r'^\$\{([^}]*)\}$').firstMatch(v);
    return m?.group(1)?.trim();
  }

  void warn(String message) => issues.add(MagicUiIssue(path, message));

  /// Reports an event, writing [value] back to the bound path first so the
  /// host sees a data model that already reflects the interaction.
  void emit(String name, {Object? value, Map<String, Object?>? arguments}) {
    final path = bindingPath('value');
    if (path != null && value != null) data?.write(path, value);
    _onEvent?.call(MagicUiEvent(
      name: name,
      nodeId: node.id,
      nodeType: node.type,
      value: value,
      arguments: arguments ?? const <String, Object?>{},
    ));
  }

  /// The action name declared for [key], defaulting to [fallback].
  String action(String key, String fallback) => string(key) ?? fallback;
}

typedef MagicUiBuilder = Widget Function(
  BuildContext context,
  MagicUiContext ui,
);

/// A named component a dynamic UI description may use.
@immutable
class MagicUiComponent {
  const MagicUiComponent({
    required this.name,
    required this.builder,
    this.acceptsChildren = false,
    this.description = '',
    this.properties = const <String, String>{},
  });

  final String name;
  final MagicUiBuilder builder;

  /// Whether `children` means anything for this component. Used only to warn
  /// when a description nests something under a leaf.
  final bool acceptsChildren;

  /// Human-readable notes, surfaced to a model as part of its prompt.
  final String description;

  /// Property name to a short type description, e.g. `{'text': 'string'}`.
  final Map<String, String> properties;
}

/// The set of components a renderer will build.
///
/// A registry is closed by design: a description can only name components the
/// host has registered. Nothing in a UI description can reach code the host
/// did not already decide to expose.
class MagicUiRegistry {
  MagicUiRegistry([Iterable<MagicUiComponent> components = const []]) {
    for (final c in components) {
      register(c);
    }
  }

  final Map<String, MagicUiComponent> _byName = <String, MagicUiComponent>{};

  Iterable<MagicUiComponent> get components => _byName.values;
  List<String> get names => _byName.keys.toList()..sort();

  void register(MagicUiComponent component) {
    _byName[component.name] = component;
  }

  MagicUiComponent? lookup(String name) => _byName[name];

  bool contains(String name) => _byName.containsKey(name);

  /// A copy with [extra] added, leaving this registry untouched.
  MagicUiRegistry extendedWith(Iterable<MagicUiComponent> extra) =>
      MagicUiRegistry(<MagicUiComponent>[..._byName.values, ...extra]);

  /// A compact catalogue description, suitable for putting in a model prompt.
  String describe() {
    final out = StringBuffer();
    for (final name in names) {
      final c = _byName[name]!;
      out.write('- $name');
      if (c.acceptsChildren) out.write(' (container)');
      if (c.description.isNotEmpty) out.write(': ${c.description}');
      if (c.properties.isNotEmpty) {
        final props =
            c.properties.entries.map((e) => '${e.key}: ${e.value}').join(', ');
        out.write('\n    properties: $props');
      }
      out.writeln();
    }
    return out.toString();
  }
}
