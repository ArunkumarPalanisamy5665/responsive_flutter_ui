import 'package:flutter/material.dart';
import 'package:magic_adaptive_ui/mg.dart';

/// Copy-and-edit settings screen.
class SettingsTemplateScreen extends StatelessWidget {
  const SettingsTemplateScreen({
    super.key,
    this.title = 'Settings',
    this.notificationsLabel = 'Push notifications',
    this.darkModeLabel = 'Dark mode',
    this.notificationsEnabled = true,
    this.darkModeEnabled = false,
    this.onNotificationsChanged,
    this.onDarkModeChanged,
  });

  final String title;
  final String notificationsLabel;
  final String darkModeLabel;
  final bool notificationsEnabled;
  final bool darkModeEnabled;
  final ValueChanged<bool>? onNotificationsChanged;
  final ValueChanged<bool>? onDarkModeChanged;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: 16.p,
          child: MGContainer(
            maxContentWidth: 640,
            child: MGCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  MGSwitchTile(
                    title: notificationsLabel,
                    value: notificationsEnabled,
                    onChanged: onNotificationsChanged ?? (_) {},
                  ),
                  const Divider(height: 1),
                  MGSwitchTile(
                    title: darkModeLabel,
                    value: darkModeEnabled,
                    onChanged: onDarkModeChanged ?? (_) {},
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
