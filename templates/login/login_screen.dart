import 'package:flutter/material.dart';
import 'package:magic_adaptive_ui/mg.dart';

/// Copy-and-edit login screen built with public `MG*` widgets and sizing.
class LoginTemplateScreen extends StatefulWidget {
  const LoginTemplateScreen({
    super.key,
    this.title = 'Welcome back',
    this.subtitle = 'Sign in to continue',
    this.emailLabel = 'Email',
    this.passwordLabel = 'Password',
    this.submitLabel = 'Sign in',
    this.forgotPasswordLabel = 'Forgot password?',
    this.isLoading = false,
    this.errorText,
    this.onSubmit,
    this.onForgotPassword,
  });

  final String title;
  final String subtitle;
  final String emailLabel;
  final String passwordLabel;
  final String submitLabel;
  final String forgotPasswordLabel;
  final bool isLoading;
  final String? errorText;
  final void Function(String email, String password)? onSubmit;
  final VoidCallback? onForgotPassword;

  @override
  State<LoginTemplateScreen> createState() => _LoginTemplateScreenState();
}

class _LoginTemplateScreenState extends State<LoginTemplateScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: 16.p,
            child: MGContainer(
              maxContentWidth: 440,
              child: MGCard(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    MGText(
                      widget.title,
                      fontSize: 24.f,
                      fontWeight: FontWeight.w700,
                      maxLines: 2,
                    ),
                    4.g,
                    MGText(
                      widget.subtitle,
                      maxLines: 2,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    20.g,
                    MGTextField(
                      controller: _emailController,
                      label: widget.emailLabel,
                      keyboardType: TextInputType.emailAddress,
                      clearable: true,
                      enabled: !widget.isLoading,
                    ),
                    12.g,
                    MGTextField(
                      controller: _passwordController,
                      label: widget.passwordLabel,
                      obscureText: true,
                      enabled: !widget.isLoading,
                    ),
                    if (widget.errorText != null) ...<Widget>[
                      10.g,
                      MGText(
                        widget.errorText!,
                        maxLines: 3,
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ],
                    if (widget.onForgotPassword != null) ...<Widget>[
                      8.g,
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton(
                          onPressed:
                              widget.isLoading ? null : widget.onForgotPassword,
                          child: Text(widget.forgotPasswordLabel),
                        ),
                      ),
                    ],
                    16.g,
                    MGButton(
                      text: widget.submitLabel,
                      expand: true,
                      isLoading: widget.isLoading,
                      onPressed: widget.isLoading
                          ? null
                          : () => widget.onSubmit?.call(
                                _emailController.text,
                                _passwordController.text,
                              ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
