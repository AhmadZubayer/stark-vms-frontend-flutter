import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:stark_vms_frontend/core/network/api_client.dart';
import 'package:stark_vms_frontend/features/auth/state/session.dart';
import 'package:stark_vms_frontend/main.dart';
import 'package:stark_vms_frontend/theme/app_theme.dart';
import 'package:stark_vms_frontend/theme/theme_controller.dart';

void main() {
  testWidgets('mobile Admin logout closes the More sheet', (tester) async {
    final controller = ThemeController(initialMode: ThemeMode.light);
    await _openApp(tester, const Size(390, 844), controller);
    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Admin'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Logout'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Dark mode'), findsNothing);
  });

  testWidgets('Admin menu only offers logout and the old routes redirect', (
    tester,
  ) async {
    final controller = ThemeController(initialMode: ThemeMode.light);
    await _openApp(tester, const Size(1440, 900), controller);
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    final router = app.routerConfig! as GoRouter;
    for (final path in ['/profile', '/admin']) {
      router.go(path);
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/');
    }
    await tester.tap(find.text('Admin'));
    await tester.pumpAndSettle();
    expect(find.text('Logout'), findsOneWidget);
    expect(find.text('Profile'), findsNothing);
    expect(find.text('Admin management'), findsNothing);
    await tester.tap(find.text('Logout'));
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/login');
  });

  testWidgets('an unknown location returns to overview with a toast', (
    tester,
  ) async {
    final controller = ThemeController(initialMode: ThemeMode.light);
    await _openApp(tester, const Size(1440, 900), controller);
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    final router = app.routerConfig! as GoRouter;

    router.go('/missing-page');
    await tester.pumpAndSettle();

    expect(router.routeInformationProvider.value.uri.path, '/');
    expect(
      find.text('Route not found. Redirected to dashboard.'),
      findsOneWidget,
    );
    expect(find.text('Fleet summary'), findsOneWidget);
  });

  testWidgets('desktop keeps the bar fixed while the selection pill slides', (
    tester,
  ) async {
    final controller = ThemeController(initialMode: ThemeMode.light);
    await _openApp(tester, const Size(1440, 900), controller);
    expect(find.text('System health'), findsOneWidget);
    expect(find.text('Connected'), findsNWidgets(2));
    final bar = find.byKey(const ValueKey('desktop-navbar'));
    final pill = find.byKey(const ValueKey('desktop-selection'));
    final barTop = tester.getTopLeft(bar);
    expect(tester.getSize(bar).height, 60);
    final start = tester.getTopLeft(pill).dx;

    await tester.tap(find.text('Drivers'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    final halfway = tester.getTopLeft(pill).dx;
    await tester.pumpAndSettle();

    expect(halfway, greaterThan(start));
    expect(tester.getTopLeft(pill).dx, greaterThan(halfway));
    expect(tester.getTopLeft(bar), barTop);
    expect(find.text('No drivers match this search.'), findsOneWidget);

    await tester.tap(find.byTooltip('Switch to dark mode'));
    await tester.pumpAndSettle();
    expect(controller.value, ThemeMode.dark);
    expect(find.byTooltip('Switch to light mode'), findsOneWidget);
    expect(find.text('No drivers match this search.'), findsOneWidget);
  });

  testWidgets('desktop notifications overlay the current page', (tester) async {
    final controller = ThemeController(initialMode: ThemeMode.light);
    await _openApp(tester, const Size(1440, 900), controller);
    await tester.tap(find.text('Drivers'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Notifications'));
    await tester.pumpAndSettle();
    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('No document expiry alerts.'), findsOneWidget);
    expect(find.text('No drivers match this search.'), findsOneWidget);

    await tester.tap(find.byTooltip('Close notifications'));
    await tester.pumpAndSettle();
    expect(find.text('Notifications'), findsNothing);
    expect(find.text('No drivers match this search.'), findsOneWidget);
  });

  testWidgets(
    'mobile icon bar opens More and keeps the theme when navigating',
    (tester) async {
      final controller = ThemeController(initialMode: ThemeMode.light);
      await _openApp(tester, const Size(320, 844), controller);
      final bar = find.byKey(const ValueKey('mobile-navbar'));
      expect(tester.getBottomLeft(bar).dy, greaterThan(780));
      expect(find.byKey(const ValueKey('desktop-navbar')), findsNothing);
      final driversButton = find.byTooltip('Drivers');
      final driversIcon = find.descendant(
        of: driversButton,
        matching: find.byIcon(Icons.groups_outlined),
      );
      final driversLabel = find.descendant(
        of: driversButton,
        matching: find.text('Drivers'),
      );
      expect(tester.widget<Icon>(driversIcon).size, 19);
      expect(
        tester.getCenter(driversLabel).dy,
        greaterThan(tester.getCenter(driversIcon).dy),
      );
      expect(find.text('Live'), findsOneWidget);

      await tester.tap(find.byTooltip('More'));
      await tester.pumpAndSettle();
      expect(find.text('StarkVMS V2', findRichText: true), findsOneWidget);
      expect(find.text('Dark mode'), findsOneWidget);

      await tester.tap(find.text('Dark mode'));
      await tester.pumpAndSettle();
      expect(controller.value, ThemeMode.dark);
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isTrue,
      );

      await tester.tap(find.text('Documents'));
      await tester.pumpAndSettle();
      expect(find.text('No documents found.'), findsOneWidget);
      expect(find.text('Dark mode'), findsNothing);
      expect(bar, findsOneWidget);
      expect(
        tester
                .widgetList<Scaffold>(find.byType(Scaffold))
                .first
                .backgroundColor ??
            Theme.of(tester.element(bar)).scaffoldBackgroundColor,
        AppColors.darkMainBackground,
      );

      await tester.tap(find.byTooltip('Vehicles'));
      await tester.pumpAndSettle();
      expect(find.text('No vehicles match this search.'), findsOneWidget);
    },
  );
}

Future<void> _openApp(
  WidgetTester tester,
  Size size,
  ThemeController controller,
) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(tester.view.reset);
  addTearDown(controller.dispose);
  final api = ApiClient(
    session: AppSession(token: 'fixture', email: 'admin@example.test'),
    transport: MockClient((request) async {
      if (request.url.path == '/api/health') {
        expect(request.headers['Authorization'], isNull);
        return http.Response(
          '{"statusCode":200,"data":{"status":"UP","databaseConnected":true}}',
          200,
        );
      }
      return request.url.path == '/api/dashboard'
          ? http.Response(
              '{"statusCode":200,"data":{"vehicles":{"total":0,"byStatus":{}},"documents":{"total":0,"expired":0,"expiringSoon":0,"warningDays":30},"maintenance":{"total":0,"byStatus":{},"completedCost":0}}}',
              200,
            )
          : http.Response(
              '{"content":[],"page":{"number":0,"size":10,"totalElements":0,"totalPages":0}}',
              200,
            );
    }),
  );
  addTearDown(api.close);
  addTearDown(api.session.dispose);
  await tester.pumpWidget(MainApp(themeController: controller, api: api));
  await tester.pumpAndSettle();
}
