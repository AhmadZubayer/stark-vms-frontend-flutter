import 'dart:convert';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:stark_vms_frontend/core/models/api_model.dart';
import 'package:stark_vms_frontend/core/network/api_client.dart';
import 'package:stark_vms_frontend/features/auth/data/auth_repository.dart';
import 'package:stark_vms_frontend/features/auth/state/session.dart';
import 'package:stark_vms_frontend/features/documents/data/document_repository.dart';
import 'package:stark_vms_frontend/features/drivers/data/driver_repository.dart';
import 'package:stark_vms_frontend/features/maintenance/data/maintenance_repository.dart';
import 'package:stark_vms_frontend/features/vehicles/data/vehicle_repository.dart';

void main() {
  test('typed scan and Alerts send the server filters', () async {
    final session = AppSession(token: 'fixture-token');
    final api = ApiClient(
      session: session,
      transport: MockClient((request) async {
        if (request.url.path.endsWith('/scan')) {
          expect(request.url.queryParameters['type'], 'FITNESS_CERTIFICATE');
          return http.Response(
            '{"statusCode":200,"data":{"expiryDate":"2027-12-04"}}',
            200,
          );
        }
        expect(request.url.queryParameters['attention'], 'true');
        expect(request.url.queryParameters['expiry'], 'EXPIRING_SOON');
        return http.Response(
          '{"statusCode":200,"data":{"content":[],"page":{"number":0,"size":10,"totalPages":0,"totalElements":0}}}',
          200,
        );
      }),
    );
    addTearDown(api.close);
    addTearDown(session.dispose);
    final docs = DocumentRepository(api);
    final file = XFile.fromData(
      Uint8List.fromList([0]),
      path: 'scan.png',
      name: 'scan.png',
    );
    expect(
      (await docs.scan(file, type: 'FITNESS_CERTIFICATE')).text('expiryDate'),
      '2027-12-04',
    );
    await docs.list(
      const ListQuery(
        page: 0,
        size: 10,
        sort: 'expiryDate,asc',
        search: '',
        filters: {'expiry': 'EXPIRING_SOON'},
      ),
      alertsOnly: true,
    );
  });

  test(
    'sign-in, server-side filters, and expired session use the API contract',
    () async {
      final session = AppSession();
      final api = ApiClient(
        session: session,
        transport: MockClient((request) async {
          if (request.url.path == '/api/auth/login') {
            expect(jsonDecode(request.body), {
              'userEmail': 'admin@example.test',
              'password': 'test-password',
            });
            expect(request.headers, isNot(contains('authorization')));
            return http.Response(
              '{"statusCode":200,"data":{"accessToken":"fixture-token","expiresIn":36000}}',
              200,
            );
          }
          expect(request.headers['authorization'], 'Bearer fixture-token');
          if (request.url.path == '/api/vehicles') {
            expect(request.url.queryParameters, {
              'q': 'DHK-01',
              'status': 'ACTIVE',
              'page': '1',
              'size': '10',
              'sort': 'vehicleNumber,asc',
            });
            return http.Response(
              '{"statusCode":200,"data":{"content":[{"id":1,"vehicleNumber":"DHK-01"}],"page":{"number":1,"size":10,"totalElements":12,"totalPages":2}}}',
              200,
            );
          }
          return http.Response(
            '{"statusCode":401,"message":"Session expired."}',
            401,
          );
        }),
      );
      addTearDown(api.close);
      addTearDown(session.dispose);

      await AuthRepository(api).login('admin@example.test', 'test-password');
      final vehicles = await VehicleRepository(api).list(
        const ListQuery(
          page: 1,
          size: 10,
          sort: 'vehicleNumber,asc',
          search: 'DHK-01',
          filters: {'status': 'ACTIVE'},
        ),
      );
      expect(vehicles.items.single.text('vehicleNumber'), 'DHK-01');
      expect(vehicles.pages, 2);
      await expectLater(
        api.get('/api/dashboard'),
        throwsA(isA<ApiException>()),
      );
      expect(session.token, isNull);
    },
  );

  test(
    'document upload sends the file and JSON metadata as separate parts',
    () async {
      final api = ApiClient(
        session: AppSession(token: 'fixture-token'),
        transport: MockClient((request) async {
          expect(request.method, 'POST');
          expect(request.url.path, '/api/vehicles/7/documents');
          expect(
            request.headers['content-type'],
            startsWith('multipart/form-data; boundary='),
          );
          final body = utf8.decode(request.bodyBytes);
          expect(body, contains('name="metadata"'));
          expect(body, contains('content-type: application/json'));
          expect(body, contains('"confirmed":true'));
          expect(body, contains('filename="tax.pdf"'));
          return http.Response(
            '{"statusCode":201,"data":{"id":"doc-id"}}',
            201,
          );
        }),
      );
      addTearDown(api.close);
      addTearDown(api.session.dispose);
      final file = XFile.fromData(
        Uint8List.fromList(utf8.encode('%PDF-test')),
        name: 'tax.pdf',
        path: 'tax.pdf',
      );
      await DocumentRepository(
        api,
      ).upload(7, file, {'type': 'TAX_TOKEN', 'confirmed': true});
    },
  );

  test(
    'maintenance and assignments use their exact HTTP methods and paths',
    () async {
      final calls = <String>[];
      final api = ApiClient(
        session: AppSession(token: 'fixture-token'),
        transport: MockClient((request) async {
          calls.add('${request.method} ${request.url.path}');
          return http.Response('', 204);
        }),
      );
      addTearDown(api.close);
      addTearDown(api.session.dispose);
      final maintenance = MaintenanceRepository(api);
      final drivers = DriverRepository(api);

      await maintenance.create(7, {'cost': 100}, completed: true);
      await maintenance.complete(9);
      expect(await drivers.currentAssignment(7), isNull);
      await drivers.assign(7, 3, null);
      await drivers.unassign(7);

      expect(calls, [
        'POST /api/vehicles/7/maintenance/completed',
        'PATCH /api/maintenance/9/complete',
        'GET /api/vehicles/7/driver',
        'PUT /api/vehicles/7/driver',
        'DELETE /api/vehicles/7/driver',
      ]);
    },
  );
}
