import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:stark_vms_frontend/core/network/api_client.dart';
import 'package:stark_vms_frontend/core/network/fleet_scope.dart';
import 'package:stark_vms_frontend/features/auth/state/session.dart';
import 'package:stark_vms_frontend/features/drivers/widgets/driver_editor.dart';

void main() {
  for (final chooseVehicle in [false, true]) {
    testWidgets(
      'assigns an available option in one panel (vehicle: $chooseVehicle)',
      (tester) async {
        final sent = <http.Request>[];
        final api = ApiClient(
          session: AppSession(token: 'test'),
          transport: MockClient((request) async {
            sent.add(request);
            return http.Response(
              request.method == 'GET'
                  ? '{"content":[{"id":7,"label":"Available option"}],"page":{"number":0,"size":20,"totalElements":1,"totalPages":1}}'
                  : '{}',
              200,
            );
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
                    onPressed: () => assignDriver(
                      context,
                      vehicleId: chooseVehicle ? null : 3,
                      driverId: chooseVehicle ? 3 : null,
                    ),
                    child: const Text('Open assignment'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open assignment'));
        await tester.pumpAndSettle();
        const panel = ValueKey('editor-panel');
        expect(find.byKey(panel), findsOneWidget);
        expect(find.text('Assignment note'), findsOneWidget);
        await tester.tap(
          find.text(
            chooseVehicle
                ? 'Select an available vehicle'
                : 'Select an available driver',
          ),
        );
        await tester.pumpAndSettle();
        final search = find.widgetWithText(
          TextField,
          chooseVehicle ? 'Search vehicle number' : 'Search driver name',
        );
        await tester.enterText(search, 'Available');
        await tester.pumpAndSettle();
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await tester.tap(find.text('Available option'));
        await tester.pumpAndSettle();
        expect(find.byKey(panel), findsOneWidget);
        await tester.enterText(find.byType(TextFormField), 'Morning shift');
        await tester.tap(find.widgetWithText(FilledButton, 'Assign'));
        await tester.pumpAndSettle();
        expect(
          sent.first.url.path,
          '/api/drivers/assignment-options/${chooseVehicle ? 'vehicles' : 'drivers'}',
        );
        expect(sent[1].url.queryParameters['q'], 'Available');
        expect(
          sent.last.url.path,
          '/api/vehicles/${chooseVehicle ? 7 : 3}/driver',
        );
        expect(jsonDecode(sent.last.body), {
          'driverId': chooseVehicle ? 3 : 7,
          'note': 'Morning shift',
          if (chooseVehicle) 'requireUnassignedVehicle': true,
        });
      },
    );
  }
}
