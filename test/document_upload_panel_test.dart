import 'dart:async';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:stark_vms_frontend/core/network/api_client.dart';
import 'package:stark_vms_frontend/features/auth/state/session.dart';
import 'package:stark_vms_frontend/features/documents/data/document_repository.dart';
import 'package:stark_vms_frontend/features/documents/widgets/document_upload_panel.dart';
import 'package:stark_vms_frontend/features/vehicles/data/vehicle_repository.dart';
import 'package:stark_vms_frontend/theme/app_theme.dart';

void main() {
  testWidgets(
    'chooses files, reviews OCR in place, and retries only unsaved documents',
    (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(1400, 900);
      addTearDown(tester.view.reset);
      final allowOcr = Completer<void>();
      final scans = <String>[];
      final uploads = <http.Request>[];
      final api = ApiClient(
        session: AppSession(token: 'fixture'),
        transport: MockClient((request) async {
          if (request.method == 'GET') {
            return http.Response(
              '{"statusCode":200,"data":{"content":[{"id":7,"vehicleNumber":"DEMO-01","brand":"Toyota","model":"Corolla"}],"page":{"number":0,"size":10,"totalElements":1,"totalPages":1}}}',
              200,
            );
          }
          if (request.url.path.endsWith('/scan')) {
            expect(request.url.path, '/api/vehicles/7/documents/scan');
            final type = request.url.queryParameters['type']!;
            scans.add(type);
            await allowOcr.future;
            return http.Response(
              '{"statusCode":200,"data":{"documentNumber":"$type-123","expiryDate":"2027-12-04"}}',
              200,
            );
          }
          expect(request.url.path, '/api/vehicles/7/documents');
          uploads.add(request);
          if (uploads.length == 2) {
            return http.Response(
              '{"statusCode":502,"message":"Storage was temporarily unavailable."}',
              502,
            );
          }
          return http.Response('{"statusCode":201,"data":{"id":"saved"}}', 201);
        }),
      );
      addTearDown(api.close);
      addTearDown(api.session.dispose);
      var picked = 0;
      var refreshes = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                child: const Text('Upload document'),
                onPressed: () => openDocumentUpload(
                  context,
                  repository: DocumentRepository(api),
                  vehicles: VehicleRepository(api),
                  onSaved: () => refreshes++,
                  pickFile: () async {
                    final name = 'fixture-${++picked}.png';
                    return XFile.fromData(Uint8List(1), name: name, path: name);
                  },
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Upload document'));
      await tester.pumpAndSettle();
      expect(find.text('Select a vehicle'), findsOneWidget);
      await tester.tap(find.text('Select a vehicle'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'DEMO');
      await tester.pumpAndSettle();
      await tester.tap(find.text('DEMO-01'));
      await tester.pumpAndSettle();
      for (final type in ['REGISTRATION_CERTIFICATE', 'TAX_TOKEN']) {
        await tester.tap(
          find.descendant(
            of: find.byKey(ValueKey('pick-document-$type')),
            matching: find.text('Add'),
          ),
        );
        await tester.pumpAndSettle();
      }
      final panel = find.byKey(const ValueKey('editor-panel'));
      final original = tester.element(panel);
      await tester.tap(find.text('Next'));
      await tester.pump();
      expect(find.text('Scanning documents'), findsOneWidget);
      expect(uploads, isEmpty);

      allowOcr.complete();
      await tester.pumpAndSettle();
      expect(scans, ['REGISTRATION_CERTIFICATE', 'TAX_TOKEN']);
      expect(tester.element(panel), same(original));
      expect(find.text('2027-12-04'), findsNWidgets(2));

      await tester.tap(find.text('Edit').first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, 'REVIEWED-123');
      await tester.tap(find.text('Apply edits'));
      await tester.pumpAndSettle();
      expect(find.text('REVIEWED-123'), findsOneWidget);
      await tester.tap(find.text('Save documents'));
      await tester.pumpAndSettle();
      expect(find.text('Saved'), findsOneWidget);
      expect(find.text('Storage was temporarily unavailable.'), findsOneWidget);
      expect(uploads.first.body, contains('"documentNumber":"REVIEWED-123"'));
      expect(uploads.first.body, contains('"confirmed":true'));

      await tester.tap(find.text('Retry remaining files'));
      await tester.pumpAndSettle();
      expect(uploads, hasLength(3));
      expect(uploads[2].body, contains('"type":"TAX_TOKEN"'));
      expect(
        uploads[2].url.queryParameters['uploadId'],
        uploads[1].url.queryParameters['uploadId'],
      );
      expect(
        uploads[0].url.queryParameters['uploadId'],
        isNot(uploads[1].url.queryParameters['uploadId']),
      );
      expect(refreshes, 2);
      expect(panel, findsNothing);
    },
  );
}
