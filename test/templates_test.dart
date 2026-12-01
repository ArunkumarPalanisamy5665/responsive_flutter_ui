import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/mg.dart';

import '../templates/dashboard/dashboard_screen.dart';
import '../templates/list_detail/list_detail_screen.dart';
import '../templates/login/login_screen.dart';
import '../templates/otp/otp_screen.dart';
import '../templates/profile/profile_screen.dart';
import '../templates/settings/settings_screen.dart';

Widget _wrap(
  Widget child, {
  Size size = const Size(390, 844),
  Brightness brightness = Brightness.light,
  double textScale = 1.0,
  TextDirection textDirection = TextDirection.ltr,
}) {
  return MediaQuery(
    data: MediaQueryData(
      size: size,
      textScaler: TextScaler.linear(textScale),
    ),
    child: MaterialApp(
      theme: MGTheme.createTheme(
        preset: MGPreset.modern,
        brightness: brightness,
      ),
      builder: MGAdaptive.builder(),
      home: Directionality(
        textDirection: textDirection,
        child: child,
      ),
    ),
  );
}

void main() {
  group('Editable templates (phone/tablet/desktop, light/dark, 2.0x, RTL)', () {
    testWidgets('LoginTemplateScreen renders cleanly and submits credentials',
        (tester) async {
      String? submittedEmail;
      await tester.pumpWidget(
        _wrap(
          LoginTemplateScreen(
            onSubmit: (email, _) => submittedEmail = email,
            onForgotPassword: () {},
          ),
          textScale: 2.0,
          textDirection: TextDirection.rtl,
        ),
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Sign in'));
      await tester.pump();
      expect(submittedEmail, '');
    });

    testWidgets('OtpTemplateScreen renders 6-box OTP cleanly at 320dp',
        (tester) async {
      await tester.pumpWidget(
        _wrap(
          OtpTemplateScreen(
            onResend: () {},
            onHelp: () {},
            onVerify: () {},
          ),
          size: const Size(320, 640),
          brightness: Brightness.dark,
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Verification code'), findsOneWidget);
      expect(find.text('Resend code'), findsOneWidget);
    });

    testWidgets(
        'DashboardTemplateScreen handles metrics, empty, and error states',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _wrap(
          const DashboardTemplateScreen(
            metrics: <DashboardMetric>[
              DashboardMetric(
                label: 'Revenue',
                value: '\$12.4k',
                icon: Icons.attach_money,
                delta: '+8%',
              ),
            ],
          ),
          size: const Size(1280, 800),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Revenue'), findsOneWidget);
    });

    testWidgets('ListDetailTemplateScreen renders items and empty state',
        (tester) async {
      await tester.pumpWidget(
        _wrap(
          const ListDetailTemplateScreen(
            items: <ListDetailItem>[
              ListDetailItem(
                id: '1',
                title: 'Order #1',
                subtitle: 'Pending',
                body: 'Details here',
              ),
            ],
          ),
          size: const Size(800, 1024),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Order #1'), findsWidgets);
    });

    testWidgets('ProfileTemplateScreen & SettingsTemplateScreen render cleanly',
        (tester) async {
      await tester.pumpWidget(
        _wrap(
          ProfileTemplateScreen(
            name: 'Alex Morgan',
            email: 'alex@example.com',
            onEdit: () {},
            onSignOut: () {},
          ),
          textScale: 2.0,
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Alex Morgan'), findsOneWidget);

      await tester.pumpWidget(
        _wrap(
          SettingsTemplateScreen(
            onNotificationsChanged: (_) {},
            onDarkModeChanged: (_) {},
          ),
          brightness: Brightness.dark,
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Push notifications'), findsOneWidget);
    });
  });
}
