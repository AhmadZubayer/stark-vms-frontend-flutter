import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:stark_vms_frontend/components/shared/file_upload_field.dart';
import 'package:stark_vms_frontend/core/network/api_client.dart';
import 'package:stark_vms_frontend/core/network/fleet_scope.dart';
import 'package:stark_vms_frontend/features/auth/state/session.dart';
import 'package:stark_vms_frontend/features/vehicles/widgets/vehicle_editor.dart';

void main() {
  testWidgets(
    'Add Vehicle scans attachments and saves the reviewed OCR metadata',
    (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(1440, 900);
      addTearDown(tester.view.reset);
      final requests = <http.Request>[];
      final api = ApiClient(
        session: AppSession(token: 'fixture'),
        transport: MockClient((request) async {
          requests.add(request);
          return switch (request.url.path) {
            '/api/documents/scan' => http.Response(
              '{"statusCode":200,"data":{"documentNumber":"OCR-901","expiryDate":"2030-02-03"}}',
              200,
            ),
            '/api/vehicles' => http.Response(
              '{"statusCode":201,"data":{"id":42}}',
              201,
            ),
            '/api/vehicles/42/documents' => http.Response(
              '{"statusCode":201,"data":{}}',
              201,
            ),
            _ => http.Response('{}', 404),
          };
        }),
      );
      addTearDown(api.close);
      addTearDown(api.session.dispose);

      await tester.pumpWidget(
        FleetScope(
          api: api,
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => editVehicle(
                    context,
                    pickFile: (_) async => XFile.fromData(
                      Uint8List.fromList([37, 80, 68, 70]),
                      name: 'registration.pdf',
                      path: 'registration.pdf',
                    ),
                  ),
                  child: const Text('Add'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      for (final (index, value) in [
        'DEMO-42',
        'Toyota',
        'Demo Fleet',
        'Hiace',
      ].indexed) {
        await tester.enterText(fields.at(index), value);
      }
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      final registration = find.widgetWithText(
        FileUploadField,
        'Registration certificate',
      );
      await tester.ensureVisible(registration);
      await tester.tap(
        find.descendant(
          of: registration,
          matching: find.text('Choose a PDF, JPG or PNG up to 5 MB'),
        ),
      );
      await tester.pumpAndSettle();

      expect(requests.single.url.path, '/api/documents/scan');
      expect(
        requests.single.url.queryParameters['type'],
        'REGISTRATION_CERTIFICATE',
      );
      expect(find.text('OCR-901'), findsOneWidget);
      await tester.ensureVisible(find.text('Edit'));
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      final ocrInput = find.byWidgetPredicate(
        (widget) =>
            widget is TextFormField && widget.controller?.text == 'OCR-901',
      );
      await tester.enterText(ocrInput, 'CONFIRMED-901');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Apply edits'));
      await tester.tap(find.text('Apply edits'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(requests.map((request) => request.url.path), [
        '/api/documents/scan',
        '/api/vehicles',
        '/api/vehicles/42/documents',
      ]);
      expect(requests.last.body, contains('"documentNumber":"CONFIRMED-901"'));
      expect(requests.last.body, contains('"expiryDate":"2030-02-03"'));
      expect(requests.last.body, contains('"confirmed":true'));
    },
  );
}
