import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:stark_vms_frontend/components/shared/editor_panel.dart';
import 'package:stark_vms_frontend/components/shared/record_details_panel.dart';
import 'package:stark_vms_frontend/core/network/api_client.dart';
import 'package:stark_vms_frontend/features/auth/state/session.dart';
import 'package:stark_vms_frontend/main.dart';
import 'package:stark_vms_frontend/theme/app_theme.dart';
import 'package:stark_vms_frontend/theme/theme_controller.dart';

void main() {
  testWidgets('vehicle rows open tabbed details without changing the route', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(1400, 900);
    addTearDown(tester.view.reset);
    final theme = ThemeController(initialMode: ThemeMode.light);
    final session = AppSession(token: 'fixture');
    http.Request? maintenancePost;
    final api = ApiClient(
      session: session,
      transport: MockClient((request) async {
        if (request.method == 'POST' &&
            request.url.path == '/api/vehicles/7/maintenance') {
          maintenancePost = request;
          return http.Response('{"statusCode":201,"data":{}}', 201);
        }
        if (request.url.path == '/api/dashboard') {
          return http.Response(
            '{"statusCode":200,"data":{"vehicles":{"total":2,"byStatus":{}},"documents":{"total":0,"expired":0,"expiringSoon":0,"warningDays":30},"maintenance":{"total":0,"byStatus":{},"completedCost":0}}}',
            200,
          );
        }
        if (request.url.path == '/api/vehicles/7/driver') {
          return http.Response(
            '{"statusCode":200,"data":{"driverName":"Samira Demo","assignedAt":"2026-12-05T00:00:00Z","note":"Demo assignment"}}',
            200,
          );
        }
        if (request.url.path == '/api/vehicles/7/drivers') {
          return http.Response(
            '{"statusCode":200,"data":{"content":[{"driverName":"Samira Demo","assignedAt":"2026-12-05T00:00:00Z"},{"driverName":"Rafiq Demo","assignedAt":"2026-12-04T00:00:00Z","unassignedAt":"2026-12-05T00:00:00Z"}],"page":{"number":0,"size":10,"totalElements":2,"totalPages":1}}}',
            200,
          );
        }
        if (request.url.path == '/api/vehicles') {
          return http.Response(
            '{"statusCode":200,"data":{"content":[{"id":7,"vehicleNumber":"DEMO-VMS-01","brand":"Toyota","model":"Corolla","company":"Demo","status":"ACTIVE","type":"CAR"},{"id":8,"vehicleNumber":"DEMO-VMS-02","brand":"Honda","model":"Civic","company":"Demo","status":"INACTIVE","type":"CAR"}],"page":{"number":0,"size":10,"totalElements":2,"totalPages":1}}}',
            200,
          );
        }
        return http.Response(
          '{"statusCode":200,"data":{"content":[],"page":{"number":0,"size":10,"totalElements":0,"totalPages":0}}}',
          200,
        );
      }),
    );
    addTearDown(theme.dispose);
    addTearDown(session.dispose);
    addTearDown(api.close);
    await tester.pumpWidget(MainApp(themeController: theme, api: api));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('desktop-navbar')),
        matching: find.text('Vehicles'),
      ),
    );
    await tester.pumpAndSettle();

    final table = find.descendant(
      of: find.byKey(const ValueKey('vehicles-table')),
      matching: find.byType(DataTable),
    );
    final data = tester.widget<DataTable>(table);
    expect(data.showCheckboxColumn, isFalse);
    expect(data.columns.map((column) => (column.label as Text).data), [
      'ID',
      'Vehicle number',
      'Brand + model',
      'Type',
      'Status',
    ]);
    expect(
      data.rows.first.color!.resolve({}),
      isNot(data.rows.last.color!.resolve({})),
    );
    await tester.tap(find.text('DEMO-VMS-01'));
    await tester.pumpAndSettle();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(
      app.routerConfig?.routeInformationProvider?.value.uri.path,
      '/vehicles',
    );
    final panel = find.byKey(const ValueKey('editor-panel'));
    expect(panel, findsOneWidget);
    for (final label in ['Details', 'Documents', 'Maintenance', 'Driver']) {
      expect(
        find.descendant(
          of: panel,
          matching: find.widgetWithText(TextButton, label),
        ),
        findsOneWidget,
      );
    }
    expect(
      find.descendant(of: panel, matching: find.text('Update details')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: panel, matching: find.text('Deactivate')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: panel, matching: find.text('Delete')),
      findsOneWidget,
    );
    await tester.tap(
      find.descendant(
        of: panel,
        matching: find.widgetWithText(TextButton, 'Documents'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No documents found.'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Driver'));
    await tester.pumpAndSettle();
    expect(find.text('CURRENT DRIVER'), findsOneWidget);
    expect(find.text('ASSIGNMENT HISTORY'), findsOneWidget);
    expect(find.text('Samira Demo'), findsNWidgets(2));
    expect(find.text('Rafiq Demo'), findsOneWidget);
    expect(find.text('Change driver'), findsOneWidget);
    expect(find.text('Newest first'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();
    final question = find.text('Delete DEMO-VMS-01?');
    expect(tester.getTopLeft(question).dy, lessThan(100));
    await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Close panel'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('desktop-navbar')),
        matching: find.text('Maintenance'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add maintenance'));
    await tester.pumpAndSettle();
    expect(panel, findsOneWidget);
    expect(find.text('Service date'), findsOneWidget);
    await tester.tap(find.text('Select a vehicle'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: panel, matching: find.text('DEMO-VMS-01')),
    );
    await tester.pumpAndSettle();
    expect(panel, findsOneWidget);
    expect(
      find.descendant(of: panel, matching: find.text('DEMO-VMS-01')),
      findsOneWidget,
    );
    final fields = find.descendant(
      of: panel,
      matching: find.byType(TextFormField),
    );
    await tester.enterText(fields.at(0), '2030-01-01');
    await tester.enterText(fields.at(1), '500');
    await tester.tap(find.descendant(of: panel, matching: find.text('Save')));
    await tester.pumpAndSettle();
    expect(maintenancePost?.body, contains('"cost":500'));
    expect(find.text('Maintenance record added.'), findsOneWidget);
    expect(panel, findsNothing);
  });

  testWidgets('the action footer holds its position while details scroll', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 680);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showEditorPanel<void>(
                context,
                (_) => RecordDetailsPanel(
                  title: 'Long record',
                  actions: [
                    DetailAction('Update details', (_) async {}, primary: true),
                  ],
                  child: const SizedBox(
                    height: 1400,
                    child: Text('Record body'),
                  ),
                ),
              ),
              child: const Text('Open row'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open row'));
    await tester.pumpAndSettle();
    final action = find.text('Update details');
    final before = tester.getCenter(action);
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -400),
    );
    await tester.pumpAndSettle();
    expect(tester.getCenter(action), before);
    expect(action.hitTestable(), findsOneWidget);
  });
}
