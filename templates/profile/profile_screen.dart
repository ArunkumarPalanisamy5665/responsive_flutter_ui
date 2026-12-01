import 'package:flutter/material.dart';
import 'package:magic_adaptive_ui/mg.dart';

/// Copy-and-edit user profile screen.
class ProfileTemplateScreen extends StatelessWidget {
  const ProfileTemplateScreen({
    super.key,
    required this.name,
    required this.email,
    this.role = 'Member',
    this.editLabel = 'Edit profile',
    this.signOutLabel = 'Sign out',
    this.isLoading = false,
    this.onEdit,
    this.onSignOut,
  });

  final String name;
  final String email;
  final String role;
  final String editLabel;
  final String signOutLabel;
  final bool isLoading;
  final VoidCallback? onEdit;
  final VoidCallback? onSignOut;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: 16.p,
          child: MGContainer(
            maxContentWidth: 560,
            child: MGCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  MGAvatar(
                    name: name,
                    size: MagicAvatarSize.xl,
                    showStatus: true,
                  ),
                  12.g,
                  MGText(name, fontSize: 20.f, fontWeight: FontWeight.w700),
                  4.g,
                  MGText(
                    email,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  8.g,
                  MGBadge(role),
                  20.g,
                  MGButton(
                    text: editLabel,
                    expand: true,
                    isLoading: isLoading,
                    onPressed: isLoading ? null : onEdit,
                  ),
                  10.g,
                  MGButton(
                    text: signOutLabel,
                    variant: MagicButtonVariant.outline,
                    expand: true,
                    onPressed: isLoading ? null : onSignOut,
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
