import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

Widget _wrap(
  Widget child, {
  double width = 390,
  double textScale = 1.0,
  TextDirection textDirection = TextDirection.ltr,
  Brightness brightness = Brightness.light,
}) {
  return MediaQuery(
    data: MediaQueryData(
      size: Size(width, 844),
      textScaler: TextScaler.linear(textScale),
    ),
    child: Directionality(
      textDirection: textDirection,
      child: MaterialApp(
        theme: MagicThemeFactory.createTheme(
          preset: MagicPreset.modern,
          brightness: brightness,
        ),
        builder: MagicAdaptive.builder(),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: width,
              child: child,
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('MagicOtpField', () {
    testWidgets('pasting full, partial, too long, and non-digit text', (
      tester,
    ) async {
      String latest = '';
      String? completed;
      await tester.pumpWidget(
        _wrap(
          MagicOtpField(
            length: 6,
            onChanged: (v) => latest = v,
            onCompleted: (v) => completed = v,
          ),
        ),
      );

      final field = find.byType(TextField);
      expect(field, findsOneWidget);

      // Partial paste.
      await tester.enterText(field, '123');
      await tester.pump();
      expect(latest, '123');
      expect(completed, isNull);

      // Non-digit text is ignored.
      await tester.enterText(field, 'abcdef');
      await tester.pump();
      expect(latest, '');
      expect(completed, isNull);

      // Mixed non-digits + full code extracts digits.
      await tester.enterText(field, '12-34 56');
      await tester.pump();
      expect(latest, '123456');
      expect(completed, '123456');

      // Too-long paste is truncated to length.
      completed = null;
      await tester.enterText(field, '987654321');
      await tester.pump();
      expect(latest, '987654');
      expect(completed, '987654');
    });

    testWidgets('typing, backspace, and editing work cleanly', (tester) async {
      String latest = '';
      String? completed;
      await tester.pumpWidget(
        _wrap(
          MagicOtpField(
            length: 4,
            onChanged: (v) => latest = v,
            onCompleted: (v) => completed = v,
          ),
        ),
      );

      await tester.tap(find.byType(MagicOtpField));
      await tester.pump();

      final field = find.byType(TextField);
      await tester.enterText(field, '1');
      await tester.pump();
      expect(latest, '1');

      await tester.enterText(field, '12');
      await tester.pump();
      expect(latest, '12');

      // Backspace via keyboard event removes the previous digit.
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();
      expect(latest, '1');

      // Edit to complete.
      await tester.enterText(field, '1234');
      await tester.pump();
      expect(latest, '1234');
      expect(completed, '1234');
    });

    testWidgets('supports lengths 4 to 8 and dynamic length changes', (
      tester,
    ) async {
      for (var len = 4; len <= 8; len++) {
        String latest = '';
        await tester.pumpWidget(
          _wrap(
            MagicOtpField(
              length: len,
              onChanged: (v) => latest = v,
            ),
          ),
        );
        final code = '12345678'.substring(0, len);
        await tester.enterText(find.byType(TextField), code);
        await tester.pump();
        expect(latest, code);
      }

      // Dynamic length change: 4 -> 6 -> 4.
      String dynamicLatest = '';
      await tester.pumpWidget(
        _wrap(
          MagicOtpField(
            length: 4,
            onChanged: (v) => dynamicLatest = v,
          ),
        ),
      );
      await tester.enterText(find.byType(TextField), '1234');
      await tester.pump();
      expect(dynamicLatest, '1234');

      await tester.pumpWidget(
        _wrap(
          MagicOtpField(
            length: 6,
            onChanged: (v) => dynamicLatest = v,
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      await tester.enterText(find.byType(TextField), '123456');
      await tester.pump();
      expect(dynamicLatest, '123456');

      await tester.pumpWidget(
        _wrap(
          MagicOtpField(
            length: 4,
            onChanged: (v) => dynamicLatest = v,
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(dynamicLatest, '1234');
    });

    testWidgets(
      'no overflow at widths 288, 320, 390 and textScale 2.0 for lengths 4, 6, 8',
      (tester) async {
        for (final width in const <double>[288, 320, 390]) {
          for (final len in const <int>[4, 6, 8]) {
            await tester.pumpWidget(
              _wrap(
                MagicOtpField(length: len),
                width: width,
                textScale: 2.0,
              ),
            );
            await tester.enterText(
              find.byType(TextField),
              '12345678'.substring(0, len),
            );
            await tester.pump();
            expect(
              tester.takeException(),
              isNull,
              reason: 'Overflow at width=$width, length=$len, textScale=2.0',
            );
          }
        }
      },
    );

    testWidgets('RTL preserves left-to-right digit order', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const MagicOtpField(length: 4),
          textDirection: TextDirection.rtl,
        ),
      );

      await tester.enterText(find.byType(TextField), '1234');
      await tester.pump();

      final dx1 = tester.getCenter(find.text('1')).dx;
      final dx2 = tester.getCenter(find.text('2')).dx;
      final dx3 = tester.getCenter(find.text('3')).dx;
      final dx4 = tester.getCenter(find.text('4')).dx;

      expect(dx1, lessThan(dx2));
      expect(dx2, lessThan(dx3));
      expect(dx3, lessThan(dx4));
    });

    testWidgets('onCompleted does not fire repeatedly for an unchanged code', (
      tester,
    ) async {
      var completedCount = 0;
      String? lastCompleted;
      final controller = TextEditingController();
      addTearDown(controller.dispose);

      Widget buildField() => _wrap(
            MagicOtpField(
              length: 4,
              controller: controller,
              onCompleted: (v) {
                completedCount++;
                lastCompleted = v;
              },
            ),
          );

      await tester.pumpWidget(buildField());
      await tester.enterText(find.byType(TextField), '4321');
      await tester.pump();
      expect(completedCount, 1);
      expect(lastCompleted, '4321');

      // Rebuilding, tapping, or re-entering the same code must not re-fire.
      await tester.pumpWidget(buildField());
      await tester.pump();
      await tester.tap(find.byType(MagicOtpField));
      await tester.pump();
      await tester.enterText(find.byType(TextField), '4321');
      await tester.pump();
      expect(completedCount, 1);

      // Editing to incomplete then completing again fires once more.
      await tester.enterText(find.byType(TextField), '432');
      await tester.pump();
      await tester.enterText(find.byType(TextField), '4329');
      await tester.pump();
      expect(completedCount, 2);
      expect(lastCompleted, '4329');
    });

    testWidgets(
      'supports SMS oneTimeCode autofill, obscureText, controller, and focusNode',
      (tester) async {
        final controller = TextEditingController(text: '98');
        final focusNode = FocusNode();
        addTearDown(() {
          controller.dispose();
          focusNode.dispose();
        });

        await tester.pumpWidget(
          _wrap(
            MagicOtpField(
              length: 4,
              obscureText: true,
              controller: controller,
              focusNode: focusNode,
            ),
          ),
        );

        final tf = tester.widget<TextField>(find.byType(TextField));
        expect(tf.autofillHints, contains(AutofillHints.oneTimeCode));
        expect(tf.obscureText, isTrue);
        expect(find.text('•'), findsNWidgets(2));
        expect(find.text('9'), findsNothing);

        focusNode.requestFocus();
        await tester.pump();
        expect(focusNode.hasFocus, isTrue);
      },
    );

    testWidgets('screen reader semantics expose textField and obscureText', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final controller = TextEditingController(text: '42');
      addTearDown(controller.dispose);

      try {
        await tester.pumpWidget(
          _wrap(
            MagicOtpField(
              length: 4,
              obscureText: true,
              controller: controller,
            ),
          ),
        );

        final node = tester.getSemantics(find.byType(EditableText));
        final data = node.getSemanticsData();
        expect(data.flagsCollection.isTextField, isTrue);
        expect(data.flagsCollection.isObscured, isTrue);

        // Visual digit boxes are excluded from semantics.
        expect(find.bySemanticsLabel('•'), findsNothing);
      } finally {
        semantics.dispose();
      }
    });

    testWidgets('shows visible focus ring when focused via keyboard/focusNode',
        (
      tester,
    ) async {
      final focusNode = FocusNode();
      addTearDown(focusNode.dispose);

      await tester.pumpWidget(
        _wrap(
          MagicOtpField(
            length: 4,
            focusNode: focusNode,
          ),
        ),
      );

      AnimatedContainer firstBox() => tester
          .widget<AnimatedContainer>(find.byType(AnimatedContainer).first);

      var dec = firstBox().decoration! as BoxDecoration;
      expect(dec.boxShadow, isNull);
      expect((dec.border! as Border).top.width, 1.0);

      // Focus via Tab key / focusNode.
      focusNode.requestFocus();
      await tester.pump();
      expect(focusNode.hasFocus, isTrue);

      dec = firstBox().decoration! as BoxDecoration;
      expect(dec.boxShadow, isNotNull);
      expect((dec.border! as Border).top.width, greaterThan(1.0));
    });

    testWidgets('renders cleanly in light and dark themes', (tester) async {
      for (final brightness in const <Brightness>[
        Brightness.light,
        Brightness.dark,
      ]) {
        await tester.pumpWidget(
          _wrap(
            const MagicOtpField(
              length: 6,
              errorText: 'Invalid code',
            ),
            brightness: brightness,
          ),
        );
        await tester.enterText(find.byType(TextField), '123456');
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(find.text('Invalid code'), findsOneWidget);
      }
    });

    testWidgets('touch height is at least 48dp including 8 digits at 288dp', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const MagicOtpField(length: 8),
          width: 288,
        ),
      );
      await tester.pump();

      expect(tester.getSize(find.byType(MagicOtpField)).height,
          greaterThanOrEqualTo(48.0));
      expect(tester.getSize(find.byType(TextField)).height,
          greaterThanOrEqualTo(48.0));
    });

    testWidgets('hides selection handle teardrop when focused and tapped', (
      tester,
    ) async {
      final controller = TextEditingController(text: '48');
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrap(
          MagicOtpField(
            length: 4,
            controller: controller,
            autofocus: true,
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.byType(MagicOtpField));
      await tester.pump();

      // Any selection handle follower in the Overlay has zero size (no teardrop).
      for (final element
          in find.byType(CompositedTransformFollower).evaluate()) {
        final box = element.renderObject! as RenderBox;
        expect(box.size, Size.zero);
      }

      // Still supports paste / typing / backspace while handle is hidden.
      await tester.enterText(find.byType(TextField), '9876');
      await tester.pump();
      expect(controller.text, '9876');

      // Touch long-press opens a Paste menu that reads from Clipboard.
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall methodCall) async {
          if (methodCall.method == 'Clipboard.getData') {
            return <String, dynamic>{'text': '43-21'};
          }
          return null;
        },
      );
      addTearDown(() {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        );
      });
      await tester.longPress(find.byType(MagicOtpField));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Paste'));
      await tester.pumpAndSettle();
      expect(controller.text, '4321');
    });

    testWidgets(
      'narrow 8-digit boxes scale height proportionally while keeping 48dp touch area',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            const MagicOtpField(length: 8),
            width: 288,
            textScale: 2.0,
          ),
        );
        await tester.pump();

        expect(tester.takeException(), isNull);
        final boxSize = tester.getSize(find.byType(AnimatedContainer).first);
        expect(boxSize.height, lessThan(48.0));
        expect(tester.getSize(find.byType(MagicOtpField)).height,
            greaterThanOrEqualTo(48.0));
        expect(tester.getSize(find.byType(TextField)).height,
            greaterThanOrEqualTo(48.0));
      },
    );

    testWidgets(
      'unfocused border meets 3:1 contrast ratio against box surface in light and dark',
      (tester) async {
        double luminance(Color c) {
          double channel(double v) => v <= 0.03928
              ? v / 12.92
              : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
          return 0.2126 * channel(c.r) +
              0.7152 * channel(c.g) +
              0.0722 * channel(c.b);
        }

        double contrastRatio(Color a, Color b) {
          final l1 = luminance(a);
          final l2 = luminance(b);
          return (math.max(l1, l2) + 0.05) / (math.min(l1, l2) + 0.05);
        }

        for (final brightness in const <Brightness>[
          Brightness.light,
          Brightness.dark,
        ]) {
          await tester.pumpWidget(
            _wrap(
              const MagicOtpField(length: 4),
              brightness: brightness,
            ),
          );
          final box = tester.widget<AnimatedContainer>(
            find.byType(AnimatedContainer).first,
          );
          final dec = box.decoration! as BoxDecoration;
          final borderColor = (dec.border! as Border).top.color;
          final fillColor = dec.color!;
          expect(
            contrastRatio(borderColor, fillColor),
            greaterThanOrEqualTo(3.0),
            reason: 'Low border contrast in $brightness',
          );
        }
      },
    );

    testWidgets('obscured dots render larger than standard digit font size', (
      tester,
    ) async {
      final c = TextEditingController(text: '12');
      addTearDown(c.dispose);

      await tester.pumpWidget(
        _wrap(
          MagicOtpField(length: 4, controller: c, obscureText: false),
        ),
      );
      final digitFontSize =
          tester.widget<Text>(find.text('1')).style?.fontSize ?? 22.0;

      await tester.pumpWidget(
        _wrap(
          MagicOtpField(length: 4, controller: c, obscureText: true),
        ),
      );
      final dotFontSize =
          tester.widget<Text>(find.text('•').first).style?.fontSize ?? 0.0;

      expect(dotFontSize, greaterThan(digitFontSize));
    });

    testWidgets(
      '6-box OTP supports title, subtitle, resend/help actions, and fits 320dp',
      (tester) async {
        var resent = false;
        var helped = false;

        await tester.pumpWidget(
          _wrap(
            MagicOtpField(
              length: 6,
              title: 'Verify code',
              subtitle: 'Enter the 6-digit code',
              resendLabel: 'Resend code',
              onResend: () => resent = true,
              helpLabel: 'Need help?',
              onHelp: () => helped = true,
            ),
            width: 320,
          ),
        );

        expect(tester.takeException(), isNull);
        expect(find.text('Verify code'), findsOneWidget);
        expect(find.text('Enter the 6-digit code'), findsOneWidget);

        await tester.tap(find.text('Resend code'));
        await tester.tap(find.text('Need help?'));
        await tester.pump();
        expect(resent, isTrue);
        expect(helped, isTrue);
      },
    );
  });
}
