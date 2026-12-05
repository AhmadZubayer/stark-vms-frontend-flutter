import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stark_vms_frontend/features/auth/login_page.dart';

void main() {
  testWidgets('password visibility control reveals and hides the password', (
    tester,
  ) async {
    await tester.pumpWidget(MaterialApp(home: LoginPage(onThemeToggle: () {})));

    expect(find.byTooltip('Show password'), findsOneWidget);
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();

    final passwordField = find.descendant(
      of: find.byType(TextFormField).last,
      matching: find.byType(TextField),
    );
    expect(tester.widget<TextField>(passwordField).obscureText, isFalse);
    expect(find.byTooltip('Hide password'), findsOneWidget);

    await tester.tap(find.byTooltip('Hide password'));
    await tester.pump();
    expect(tester.widget<TextField>(passwordField).obscureText, isTrue);
  });

  testWidgets('desktop login splits the card and shows the linked footer', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(1200, 800);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(home: LoginPage(onThemeToggle: () {})));

    final form = find.byKey(const ValueKey('login-form-pane'));
    final visual = find.byKey(const ValueKey('login-visual-pane'));
    expect(tester.getSize(form).width, tester.getSize(visual).width);
    final copyright = find.text('© 2026 StarkVMS');
    final credit = find.text('Ahmad Zubayer');
    expect(copyright, findsOneWidget);
    expect(credit, findsOneWidget);
    expect(
      tester.getTopLeft(credit).dy,
      greaterThan(tester.getTopLeft(copyright).dy),
    );
  });
}
