import 'package:flutter/material.dart';

import '../components/magic_accordion.dart';
import '../components/magic_avatar.dart';
import '../components/magic_badge.dart';
import '../components/magic_empty_state.dart';
import '../components/magic_info_pill.dart';
import '../components/magic_panel.dart';
import '../components/magic_progress_banner.dart';
import '../components/magic_promo_banner.dart';
import '../components/magic_search_bar.dart';
import '../components/magic_section_header.dart';
import '../components/magic_skeleton.dart';
import '../components/magic_stat_card.dart';
import '../components/magic_state_view.dart';
import '../design/tone.dart';
import '../layouts/adaptive_container.dart';
import '../layouts/smart_flex.dart';
import '../layouts/smart_grid.dart';
import '../typography/fluid_typography.dart';
import 'magic_ui_registry.dart';

/// The components a generated UI description may use out of the box.
///
/// Every one of them is an existing `magic_adaptive_ui` widget. That is the
/// point: a description is a way to arrange this package's responsive
/// widgets, not a second rendering engine that happens to live beside it.
/// Anything registered here is therefore already fluid, already reflows and
/// already honours the design tokens.
MagicUiRegistry magicUiCatalog() => MagicUiRegistry(<MagicUiComponent>[
      _column,
      _row,
      _grid,
      _container,
      _panel,
      _card,
      _stat,
      _text,
      _badge,
      _icon,
      _image,
      _divider,
      _gap,
      _button,
      _textField,
      _checkbox,
      _switchField,
      _slider,
      _choice,
      _listView,
      _emptyState,
      _progress,
      _searchBar,
      _sectionHeader,
      _promoBanner,
      _progressBanner,
      _infoPill,
      _avatar,
      _skeleton,
      _stateView,
      _accordion,
    ]);

// --------------------------------------------------------------- layout

final _column = MagicUiComponent(
  name: 'Column',
  acceptsChildren: true,
  description: 'Vertical stack.',
  properties: <String, String>{
    'gap': 'number',
    'crossAxisAlignment': 'start | center | end | stretch',
  },
  builder: (context, ui) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: _cross(ui.string('crossAxisAlignment')),
    children: _spaced(ui.children, ui.number('gap') ?? 0, Axis.vertical),
  ),
);

final _row = MagicUiComponent(
  name: 'Row',
  acceptsChildren: true,
  description: 'Horizontal row that becomes a column when space runs out.',
  properties: <String, String>{
    'gap': 'number',
    'collapseBreakpoint': 'number',
    'crossAxisAlignment': 'start | center | end | stretch',
  },
  builder: (context, ui) => SmartFlex(
    gap: ui.number('gap') ?? 12,
    collapseBreakpoint: ui.number('collapseBreakpoint'),
    crossAxisAlignment: _cross(ui.string('crossAxisAlignment')),
    // Every child is a SmartFlexItem, not a raw widget. Laid out
    // horizontally that bounds each child's width, so a long button label
    // ellipsises instead of taking its intrinsic width and overflowing the
    // row; collapsed to a column SmartFlex drops the flex again, which a
    // raw Expanded here could not survive.
    children: <Widget>[
      for (final child in ui.children) SmartFlexItem(child: child),
    ],
  ),
);

final _grid = MagicUiComponent(
  name: 'Grid',
  acceptsChildren: true,
  description: 'Responsive grid; the column count follows the width.',
  properties: <String, String>{
    'minItemWidth': 'number',
    'spacing': 'number',
    'maxColumns': 'number',
    'balanceRows': 'boolean',
  },
  builder: (context, ui) => SmartGrid(
    minItemWidth: ui.number('minItemWidth') ?? 220,
    spacing: ui.number('spacing') ?? 16,
    runSpacing: ui.number('runSpacing') ?? ui.number('spacing') ?? 16,
    maxColumns: ui.number('maxColumns')?.round(),
    balanceRows: ui.boolean('balanceRows') ?? true,
    sizing: SmartGridSizing.intrinsic,
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    children: ui.children,
  ),
);

final _container = MagicUiComponent(
  name: 'Container',
  acceptsChildren: true,
  description: 'Centres and clamps content to a readable width.',
  properties: <String, String>{'maxContentWidth': 'number'},
  builder: (context, ui) => AdaptiveContainer(
    maxContentWidth: ui.number('maxContentWidth'),
    child: ui.node.children.isEmpty
        ? const SizedBox.shrink()
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: ui.children,
          ),
  ),
);

final _listView = MagicUiComponent(
  name: 'List',
  acceptsChildren: true,
  description: 'Vertical list of children, separated by dividers.',
  properties: <String, String>{'divided': 'boolean'},
  builder: (context, ui) {
    final kids = ui.children;
    if (!(ui.boolean('divided') ?? false)) {
      return Column(mainAxisSize: MainAxisSize.min, children: kids);
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (var i = 0; i < kids.length; i++) ...<Widget>[
          if (i > 0) const Divider(height: 1),
          kids[i],
        ],
      ],
    );
  },
);

// -------------------------------------------------------------- surfaces

final _panel = MagicUiComponent(
  name: 'Panel',
  acceptsChildren: true,
  description: 'Titled surface holding other components.',
  properties: <String, String>{
    'title': 'string',
    'subtitle': 'string',
    'actionLabel': 'string',
    'onAction': 'action name',
  },
  builder: (context, ui) => MagicPanel(
    title: ui.string('title'),
    subtitle: ui.string('subtitle'),
    actionLabel: ui.string('actionLabel'),
    onAction: ui.node.properties.containsKey('actionLabel')
        ? () => ui.emit(ui.action('onAction', 'action'))
        : null,
    child: ui.node.children.isEmpty
        ? const SizedBox.shrink()
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: ui.children,
          ),
  ),
);

final _card = MagicUiComponent(
  name: 'Card',
  acceptsChildren: true,
  description: 'Plain surface without a title.',
  builder: (context, ui) => MagicPanel(
    child: ui.node.children.isEmpty
        ? const SizedBox.shrink()
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: ui.children,
          ),
  ),
);

final _stat = MagicUiComponent(
  name: 'Stat',
  description: 'A single metric: label, value and optional delta.',
  properties: <String, String>{
    'label': 'string',
    'value': 'string',
    'delta': 'string',
    'tone': 'neutral | info | success | warning | danger | accent',
    'deltaTone': 'same as tone',
    'caption': 'string',
    'icon': 'icon name',
  },
  builder: (context, ui) => MagicStatCard(
    label: ui.string('label') ?? '',
    value: ui.string('value') ?? '',
    delta: ui.string('delta'),
    caption: ui.string('caption'),
    tone: _tone(ui.string('tone')) ?? MagicTone.info,
    deltaTone: _tone(ui.string('deltaTone')),
    icon: magicUiIcon(ui.string('icon')),
    onTap: ui.node.properties.containsKey('onTap')
        ? () => ui.emit(ui.action('onTap', 'tap'))
        : null,
  ),
);

final _emptyState = MagicUiComponent(
  name: 'EmptyState',
  description: 'Placeholder for a section with nothing in it.',
  properties: <String, String>{
    'title': 'string',
    'message': 'string',
    'icon': 'icon name',
  },
  builder: (context, ui) => MagicEmptyState(
    title: ui.string('title') ?? '',
    message: ui.string('message'),
    icon: magicUiIcon(ui.string('icon')),
  ),
);

// --------------------------------------------------------------- content

final _text = MagicUiComponent(
  name: 'Text',
  description: 'Text that scales with the viewport.',
  properties: <String, String>{
    'text': 'string',
    'role': 'displayLarge .. labelSmall',
    'maxLines': 'number',
    'align': 'start | center | end',
  },
  builder: (context, ui) => FluidText(
    ui.string('text') ?? '',
    role: _role(ui.string('role')),
    maxLines: ui.number('maxLines')?.round(),
    textAlign: _align(ui.string('align')),
    overflow: ui.number('maxLines') == null ? null : TextOverflow.ellipsis,
  ),
);

final _badge = MagicUiComponent(
  name: 'Badge',
  description: 'Small status pill.',
  properties: <String, String>{
    'label': 'string',
    'tone': 'neutral | info | success | warning | danger | accent',
  },
  builder: (context, ui) => MagicBadge(
    ui.string('label') ?? '',
    tone: _tone(ui.string('tone')) ?? MagicTone.neutral,
    icon: magicUiIcon(ui.string('icon')),
  ),
);

final _icon = MagicUiComponent(
  name: 'Icon',
  description: 'A Material icon, chosen by name.',
  properties: <String, String>{'name': 'icon name', 'size': 'number'},
  builder: (context, ui) {
    final name = ui.string('name');
    final data = magicUiIcon(name);
    if (data == null && name != null) {
      // Never silently substitute: the author needs to know the name missed.
      ui.warn('no icon named "$name"; using a neutral placeholder');
    }
    return Icon(data ?? Icons.help_outline,
        size: ui.number('size', min: 4, max: 512));
  },
);

final _image = MagicUiComponent(
  name: 'Image',
  description: 'Network image with a labelled placeholder on failure.',
  properties: <String, String>{
    'url': 'string',
    'height': 'number',
    'fit': 'cover | contain | fill',
  },
  builder: (context, ui) {
    final url = ui.string('url');
    final height = ui.number('height', min: 1, max: 2000);
    if (url == null || url.isEmpty) {
      ui.warn('Image has no "url"');
      return _imageFallback(context, height, 'No image source');
    }
    return SizedBox(
      height: height,
      child: Image.network(
        url,
        fit: _fit(ui.string('fit')),
        errorBuilder: (context, _, __) =>
            _imageFallback(context, height, 'Image unavailable'),
      ),
    );
  },
);

Widget _imageFallback(BuildContext context, double? height, String label) {
  final scheme = Theme.of(context).colorScheme;
  return Container(
    height: height ?? 120,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: scheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(label, style: Theme.of(context).textTheme.labelSmall),
  );
}

final _divider = MagicUiComponent(
  name: 'Divider',
  description: 'Horizontal rule.',
  builder: (context, ui) => const Divider(height: 1),
);

final _gap = MagicUiComponent(
  name: 'Gap',
  description: 'Fixed empty space.',
  properties: <String, String>{'height': 'number', 'width': 'number'},
  builder: (context, ui) => SizedBox(
    height: ui.number('height') ?? 0,
    width: ui.number('width') ?? 0,
  ),
);

final _progress = MagicUiComponent(
  name: 'Progress',
  description: 'Determinate bar when "value" is set, spinner otherwise.',
  properties: <String, String>{'value': 'number 0..1'},
  builder: (context, ui) {
    final v = ui.number('value');
    return v == null
        ? const Center(child: CircularProgressIndicator())
        : LinearProgressIndicator(value: v.clamp(0.0, 1.0));
  },
);

// ------------------------------------------------------------ interaction

final _button = MagicUiComponent(
  name: 'Button',
  description: 'Raises an event when pressed.',
  properties: <String, String>{
    'label': 'string',
    'onPressed': 'action name',
    'variant': 'filled | outlined | text',
    'icon': 'icon name',
    'enabled': 'boolean',
  },
  builder: (context, ui) {
    // A generated label can be any length, and a Row of buttons with a long
    // one overflowed rather than shortening. A button shows one line and
    // ellipsises; the full text is still there for a screen reader.
    final text = ui.string('label') ?? '';
    final label = Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      semanticsLabel: text,
    );
    final enabled = ui.boolean('enabled') ?? true;
    final onPressed =
        enabled ? () => ui.emit(ui.action('onPressed', 'press')) : null;
    final icon = magicUiIcon(ui.string('icon'));
    switch (ui.string('variant')) {
      case 'outlined':
        return icon == null
            ? OutlinedButton(onPressed: onPressed, child: label)
            : OutlinedButton.icon(
                onPressed: onPressed, icon: Icon(icon), label: label);
      case 'text':
        return icon == null
            ? TextButton(onPressed: onPressed, child: label)
            : TextButton.icon(
                onPressed: onPressed, icon: Icon(icon), label: label);
      default:
        return icon == null
            ? FilledButton(onPressed: onPressed, child: label)
            : FilledButton.icon(
                onPressed: onPressed, icon: Icon(icon), label: label);
    }
  },
);

final _textField = MagicUiComponent(
  name: 'TextField',
  description: 'Single-line input bound to a data-model path.',
  properties: <String, String>{
    'label': 'string',
    'hint': 'string',
    'value': r'binding, e.g. ${form/email}',
    'onChanged': 'action name',
    'obscure': 'boolean',
  },
  builder: (context, ui) => _BoundTextField(
    key: ValueKey<String>('${ui.path}#textfield'),
    label: ui.string('label'),
    hint: ui.string('hint'),
    value: ui.string('value') ?? '',
    obscure: ui.boolean('obscure') ?? false,
    onChanged: (v) => ui.emit(ui.action('onChanged', 'change'), value: v),
  ),
);

final _checkbox = MagicUiComponent(
  name: 'CheckBox',
  description: 'Boolean input bound to a data-model path.',
  properties: <String, String>{
    'label': 'string',
    'value': r'binding, e.g. ${form/agreed}',
    'onChanged': 'action name',
  },
  builder: (context, ui) => CheckboxListTile(
    title: Text(ui.string('label') ?? ''),
    value: ui.boolean('value') ?? false,
    controlAffinity: ListTileControlAffinity.leading,
    contentPadding: EdgeInsets.zero,
    onChanged: (v) => ui.emit(ui.action('onChanged', 'change'), value: v),
  ),
);

final _switchField = MagicUiComponent(
  name: 'Switch',
  description: 'Boolean toggle bound to a data-model path.',
  properties: <String, String>{
    'label': 'string',
    'value': 'binding',
    'onChanged': 'action name',
  },
  builder: (context, ui) => SwitchListTile(
    title: Text(ui.string('label') ?? ''),
    value: ui.boolean('value') ?? false,
    contentPadding: EdgeInsets.zero,
    onChanged: (v) => ui.emit(ui.action('onChanged', 'change'), value: v),
  ),
);

final _slider = MagicUiComponent(
  name: 'Slider',
  description: 'Numeric input bound to a data-model path.',
  properties: <String, String>{
    'value': 'binding',
    'min': 'number',
    'max': 'number',
    'onChanged': 'action name',
  },
  builder: (context, ui) {
    final min = ui.number('min') ?? 0;
    final max = ui.number('max') ?? 1;
    final raw = ui.number('value') ?? min;
    return Slider(
      value: raw.clamp(min, max),
      min: min,
      max: max < min ? min : max,
      onChanged: (v) => ui.emit(ui.action('onChanged', 'change'), value: v),
    );
  },
);

final _choice = MagicUiComponent(
  name: 'ChoicePicker',
  description: 'Pick one of "options".',
  properties: <String, String>{
    'label': 'string',
    'options': 'list of strings',
    'value': 'binding',
    'onChanged': 'action name',
  },
  builder: (context, ui) {
    final options = (ui.list('options') ?? const <Object?>[])
        .map((o) => o?.toString() ?? '')
        .toList();
    if (options.isEmpty) {
      ui.warn('ChoicePicker has no "options"');
      return const SizedBox.shrink();
    }
    final current = ui.string('value');
    return DropdownButtonFormField<String>(
      // ignore: deprecated_member_use
      value: options.contains(current) ? current : null,
      decoration: InputDecoration(labelText: ui.string('label')),
      items: <DropdownMenuItem<String>>[
        for (final o in options)
          DropdownMenuItem<String>(value: o, child: Text(o)),
      ],
      onChanged: (v) => ui.emit(ui.action('onChanged', 'change'), value: v),
    );
  },
);

/// A text field whose controller survives rebuilds of the surrounding tree.
///
/// Rebuilding a `TextField` with a fresh controller on every data-model
/// change sends the caret back to position zero on each keystroke. Keeping
/// the controller in state and only writing to it when the bound value
/// changes from the outside avoids that.
class _BoundTextField extends StatefulWidget {
  const _BoundTextField({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
    this.hint,
    this.obscure = false,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final String? label;
  final String? hint;
  final bool obscure;

  @override
  State<_BoundTextField> createState() => _BoundTextFieldState();
}

class _BoundTextFieldState extends State<_BoundTextField> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.value);

  @override
  void didUpdateWidget(covariant _BoundTextField old) {
    super.didUpdateWidget(old);
    if (widget.value != _controller.text) {
      _controller.value = _controller.value.copyWith(
        text: widget.value,
        selection: TextSelection.collapsed(offset: widget.value.length),
        composing: TextRange.empty,
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
        controller: _controller,
        obscureText: widget.obscure,
        decoration: InputDecoration(
          labelText: widget.label,
          hintText: widget.hint,
        ),
        onChanged: widget.onChanged,
      );
}

// ------------------------------------------------------------- conversions

List<Widget> _spaced(List<Widget> children, double gap, Axis axis) {
  if (gap <= 0 || children.length < 2) return children;
  return <Widget>[
    for (var i = 0; i < children.length; i++) ...<Widget>[
      if (i > 0)
        SizedBox(
          height: axis == Axis.vertical ? gap : 0,
          width: axis == Axis.horizontal ? gap : 0,
        ),
      children[i],
    ],
  ];
}

CrossAxisAlignment _cross(String? name) {
  switch (name) {
    case 'center':
      return CrossAxisAlignment.center;
    case 'end':
      return CrossAxisAlignment.end;
    case 'stretch':
      return CrossAxisAlignment.stretch;
    default:
      return CrossAxisAlignment.start;
  }
}

TextAlign? _align(String? name) {
  switch (name) {
    case 'center':
      return TextAlign.center;
    case 'end':
      return TextAlign.end;
    case 'start':
      return TextAlign.start;
    default:
      return null;
  }
}

BoxFit _fit(String? name) {
  switch (name) {
    case 'contain':
      return BoxFit.contain;
    case 'fill':
      return BoxFit.fill;
    default:
      return BoxFit.cover;
  }
}

MagicTone? _tone(String? name) {
  if (name == null) return null;
  for (final t in MagicTone.values) {
    if (t.name == name) return t;
  }
  return null;
}

FluidTextRole _role(String? name) {
  if (name == null) return FluidTextRole.bodyMedium;
  for (final r in FluidTextRole.values) {
    if (r.name == name) return r;
  }
  return FluidTextRole.bodyMedium;
}

/// Maps an icon name to a Material icon.
///
/// Deliberately a fixed table rather than a reflective lookup: tree shaking
/// removes icons that no code names, so a dynamic lookup would either break
/// in release builds or force the whole icon font into every app that
/// depends on this package.
IconData? magicUiIcon(String? name) => name == null ? null : _icons[name];

// --------------------------------------------------------- modern ui kit

final _searchBar = MagicUiComponent(
  name: 'SearchBar',
  description: 'Single-surface search field with optional filter action.',
  properties: <String, String>{
    'hint': 'string',
    'bind': 'data path',
    'filterAction': 'event name',
  },
  builder: (context, ui) => MagicSearchBar(
    hintText: ui.string('hint') ?? 'Search...',
    onChanged: (v) {
      final path = ui.node.properties['bind']?.toString();
      if (path != null) ui.data?.write(path, v);
    },
    onFilterTap: ui.string('filterAction') != null
        ? () => ui.emit(ui.string('filterAction')!)
        : null,
  ),
);

final _sectionHeader = MagicUiComponent(
  name: 'SectionHeader',
  description: 'Bold section heading with optional See All action.',
  properties: <String, String>{
    'title': 'string',
    'actionLabel': 'string',
    'action': 'event name',
  },
  builder: (context, ui) => MagicSectionHeader(
    title: ui.string('title') ?? '',
    actionLabel: ui.string('actionLabel'),
    onAction: ui.string('action') != null
        ? () => ui.emit(ui.string('action')!)
        : null,
  ),
);

final _promoBanner = MagicUiComponent(
  name: 'PromoBanner',
  description: 'Promotional offer card with eyebrow, headline, and CTA.',
  properties: <String, String>{
    'eyebrow': 'string',
    'headline': 'string',
    'subtitle': 'string',
    'actionLabel': 'string',
    'action': 'event name',
  },
  builder: (context, ui) => MagicPromoBanner(
    eyebrow: ui.string('eyebrow'),
    headline: ui.string('headline') ?? '',
    subtitle: ui.string('subtitle'),
    actionLabel: ui.string('actionLabel'),
    onAction: ui.string('action') != null
        ? () => ui.emit(ui.string('action')!)
        : null,
  ),
);

final _progressBanner = MagicUiComponent(
  name: 'ProgressBanner',
  description: 'Tinted banner with icon, message, and progress bar.',
  properties: <String, String>{
    'message': 'string',
    'progress': 'number 0..1',
    'icon': 'icon name',
  },
  builder: (context, ui) => MagicProgressBanner(
    message: ui.string('message') ?? '',
    progress: ui.number('progress', min: 0, max: 1) ?? 0.5,
    icon: magicUiIcon(ui.string('icon')) ?? Icons.local_shipping_outlined,
  ),
);

final _infoPill = MagicUiComponent(
  name: 'InfoPill',
  description: 'Compact metric pill with icon, value, and subtitle.',
  properties: <String, String>{
    'icon': 'icon name',
    'title': 'string',
    'subtitle': 'string',
  },
  builder: (context, ui) => MagicInfoPill(
    icon: magicUiIcon(ui.string('icon')) ?? Icons.info_outline,
    title: ui.string('title') ?? '',
    subtitle: ui.string('subtitle') ?? '',
  ),
);

final _avatar = MagicUiComponent(
  name: 'Avatar',
  description: 'User avatar with initials and optional online status dot.',
  properties: <String, String>{
    'name': 'string',
    'size': 'sm | md | lg | xl',
    'showStatus': 'boolean',
    'online': 'boolean',
  },
  builder: (context, ui) {
    final size = switch (ui.string('size')) {
      'sm' => MagicAvatarSize.sm,
      'lg' => MagicAvatarSize.lg,
      'xl' => MagicAvatarSize.xl,
      _ => MagicAvatarSize.md,
    };
    return MagicAvatar(
      name: ui.string('name'),
      size: size,
      showStatus: ui.boolean('showStatus') ?? false,
      online: ui.boolean('online') ?? true,
    );
  },
);

final _skeleton = MagicUiComponent(
  name: 'Skeleton',
  description: 'Animated skeleton placeholder.',
  properties: <String, String>{
    'width': 'number',
    'height': 'number',
    'circle': 'boolean',
  },
  builder: (context, ui) => MagicSkeleton(
    width: ui.number('width', min: 8, max: 2000),
    height: ui.number('height', min: 8, max: 600) ?? 16,
    circle: ui.boolean('circle') ?? false,
  ),
);

final _stateView = MagicUiComponent(
  name: 'StateView',
  description: 'Empty, error, success, or offline state card.',
  properties: <String, String>{
    'kind': 'empty | error | success | offline',
    'title': 'string',
    'message': 'string',
    'actionLabel': 'string',
    'action': 'event name',
  },
  builder: (context, ui) {
    final kind = switch (ui.string('kind')) {
      'error' => MagicStateKind.error,
      'success' => MagicStateKind.success,
      'offline' => MagicStateKind.offline,
      _ => MagicStateKind.empty,
    };
    return MagicStateView(
      kind: kind,
      title: ui.string('title') ?? 'Notice',
      message: ui.string('message') ?? '',
      actionLabel: ui.string('actionLabel'),
      onAction: ui.string('action') != null
          ? () => ui.emit(ui.string('action')!)
          : null,
    );
  },
);

final _accordion = MagicUiComponent(
  name: 'Accordion',
  acceptsChildren: true,
  description: 'Expandable section with title, subtitle, and body.',
  properties: <String, String>{
    'title': 'string',
    'subtitle': 'string',
    'expanded': 'boolean',
  },
  builder: (context, ui) => MagicAccordion(
    title: ui.string('title') ?? '',
    subtitle: ui.string('subtitle'),
    initiallyExpanded: ui.boolean('expanded') ?? false,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: ui.children,
    ),
  ),
);

const Map<String, IconData> _icons = <String, IconData>{
  'add': Icons.add,
  'alert': Icons.warning_amber,
  'archive': Icons.archive_outlined,
  'bell': Icons.notifications_outlined,
  'bookmark': Icons.bookmark_outline,
  'calendar': Icons.calendar_today,
  'cart': Icons.shopping_cart_outlined,
  'chart': Icons.bar_chart,
  'check': Icons.check_circle_outline,
  'chevron': Icons.chevron_right,
  'clock': Icons.schedule,
  'close': Icons.close,
  'cloud': Icons.cloud_outlined,
  'delete': Icons.delete_outline,
  'document': Icons.description_outlined,
  'download': Icons.download_outlined,
  'edit': Icons.edit_outlined,
  'error': Icons.error_outline,
  'filter': Icons.tune,
  'folder': Icons.folder_outlined,
  'grid': Icons.grid_view,
  'heart': Icons.favorite_border,
  'help': Icons.help_outline,
  'home': Icons.home_outlined,
  'image': Icons.image_outlined,
  'inbox': Icons.inbox_outlined,
  'info': Icons.info_outline,
  'link': Icons.link,
  'list': Icons.list,
  'lock': Icons.lock_outline,
  'mail': Icons.mail_outline,
  'menu': Icons.menu,
  'money': Icons.payments_outlined,
  'palette': Icons.palette_outlined,
  'people': Icons.group_outlined,
  'percent': Icons.percent,
  'person': Icons.person_outline,
  'play': Icons.play_arrow,
  'refresh': Icons.refresh,
  'search': Icons.search,
  'send': Icons.send_outlined,
  'settings': Icons.settings_outlined,
  'share': Icons.share_outlined,
  'star': Icons.star_border,
  'store': Icons.storefront_outlined,
  'tag': Icons.local_offer_outlined,
  'trending_down': Icons.trending_down,
  'trending_up': Icons.trending_up,
  'upload': Icons.upload_outlined,
  'user': Icons.person_outline,
  'warning': Icons.warning_amber,
};

/// Every icon name the catalogue understands, for prompts and docs.
List<String> get magicUiIconNames => _icons.keys.toList()..sort();
