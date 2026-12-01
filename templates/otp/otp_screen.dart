import 'package:flutter/material.dart';
import 'package:magic_adaptive_ui/mg.dart';

/// Copy-and-edit 6-digit OTP verification screen.
class OtpTemplateScreen extends StatelessWidget {
  const OtpTemplateScreen({
    super.key,
    this.title = 'Verification code',
    this.subtitle = 'Enter the 6-digit code sent to your device.',
    this.resendLabel = 'Resend code',
    this.helpLabel = 'Need help?',
    this.verifyLabel = 'Verify',
    this.length = 6,
    this.controller,
    this.focusNode,
    this.isLoading = false,
    this.errorText,
    this.onChanged,
    this.onCompleted,
    this.onVerify,
    this.onResend,
    this.onHelp,
  });

  final String title;
  final String subtitle;
  final String resendLabel;
  final String helpLabel;
  final String verifyLabel;
  final int length;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final bool isLoading;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onCompleted;
  final VoidCallback? onVerify;
  final VoidCallback? onResend;
  final VoidCallback? onHelp;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: 16.p,
            child: MGContainer(
              maxContentWidth: 480,
              child: MGCard(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    MGOtpField(
                      length: length,
                      controller: controller,
                      focusNode: focusNode,
                      enabled: !isLoading,
                      title: title,
                      subtitle: subtitle,
                      errorText: errorText,
                      resendLabel: onResend != null ? resendLabel : null,
                      onResend: onResend,
                      helpLabel: onHelp != null ? helpLabel : null,
                      onHelp: onHelp,
                      onChanged: onChanged,
                      onCompleted: onCompleted,
                    ),
                    20.g,
                    MGButton(
                      text: verifyLabel,
                      expand: true,
                      isLoading: isLoading,
                      onPressed: isLoading ? null : onVerify,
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
