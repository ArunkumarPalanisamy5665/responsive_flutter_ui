import 'package:flutter/material.dart';
import '../design/design_presets.dart';
import 'magic_chip.dart';

/// A runtime preset & brightness switcher widget for apps and galleries.
class MagicThemeSwitcher extends StatelessWidget {
  const MagicThemeSwitcher({
    super.key,
    required this.preset,
    required this.brightness,
    required this.onPresetChanged,
    required this.onBrightnessChanged,
  });

  final MagicPreset preset;
  final Brightness brightness;
  final ValueChanged<MagicPreset> onPresetChanged;
  final ValueChanged<Brightness> onBrightnessChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            for (final p in MagicPreset.values)
              MagicChip(
                label: p.name,
                selected: p == preset,
                onTap: () => onPresetChanged(p),
              ),
          ],
        ),
        const SizedBox(height: 10),
        MagicChip(
          leading: Icon(
            brightness == Brightness.dark
                ? Icons.dark_mode_rounded
                : Icons.light_mode_rounded,
            size: 16,
          ),
          label: brightness == Brightness.dark ? 'Dark Mode' : 'Light Mode',
          selected: true,
          onTap: () => onBrightnessChanged(
            brightness == Brightness.dark ? Brightness.light : Brightness.dark,
          ),
        ),
      ],
    );
  }
}
