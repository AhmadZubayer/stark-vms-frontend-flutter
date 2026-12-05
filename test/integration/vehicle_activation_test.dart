import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:stark_vms_frontend/core/network/api_client.dart';
import 'package:stark_vms_frontend/core/network/fleet_scope.dart';
import 'package:stark_vms_frontend/features/auth/state/session.dart';
import 'package:stark_vms_frontend/features/vehicles/data/vehicle_repository.dart';
import 'package:stark_vms_frontend/features/vehicles/widgets/vehicle_details_panel.dart';

void main() {
  testWidgets('activation conflict lets the user open vehicle documents', (
    tester,
  ) async {
    const warning =
        'Please update the expired documents to activate this vehicle.';
    const vehicle = {
      'id': 1,
      'vehicleNumber': 'CAR-1',
      'brand': 'Example',
      'company': 'Fleet',
      'model': 'Model',
      'type': 'CAR',
      'status': 'INACTIVE',
    };
    var activationAttempts = 0;
    final session = AppSession();
    final api = ApiClient(
      session: session,
      transport: MockClient((request) async {
        if (request.method == 'PUT' && request.url.path == '/api/vehicles/1') {
          activationAttempts++;
          expect(jsonDecode(request.body)['status'], 'ACTIVE');
          return http.Response(jsonEncode({'message': warning}), 409);
        }
        expect(request.method, 'GET');
        expect(
          request.url.path,
          anyOf('/api/vehicles/1/documents', '/api/vehicles/1/maintenance'),
        );
        return http.Response(
          jsonEncode({
            'content': [],
            'number': 0,
            'size': 20,
            'totalElements': 0,
            'totalPages': 0,
          }),
          200,
        );
      }),
    );
    addTearDown(session.dispose);
    addTearDown(api.close);
    await tester.pumpWidget(
      FleetScope(
        api: api,
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showVehicleDetails(
                  context,
                  VehicleRepository(api),
                  vehicle,
                  () => fail(
                    'The rejected activation must not change the vehicle.',
                  ),
                ),
                child: const Text('Open vehicle'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open vehicle'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Activate'));
    await tester.pumpAndSettle();
    expect(activationAttempts, 1);
    expect(find.text(warning), findsOneWidget);

    await tester.tap(find.text('View documents'));
    await tester.pumpAndSettle();
    expect(find.text(warning), findsNothing);
    expect(find.text('Activate'), findsOneWidget);
    expect(find.text('Upload document'), findsOneWidget);
  });
}
