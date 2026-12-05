import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:stark_vms_frontend/core/network/api_client.dart';
import 'package:stark_vms_frontend/features/auth/state/session.dart';
import 'package:stark_vms_frontend/features/drivers/data/driver_repository.dart';

void main() {
  test('assignment search accepts an empty page of available options', () async {
    final api = ApiClient(
      session: AppSession(token: 'test'),
      transport: MockClient((request) async {
        expect(request.url.path, '/api/drivers/assignment-options/vehicles');
        return http.Response(
          '{"content":[],"page":{"number":0,"size":20,"totalElements":0,"totalPages":0}}',
          200,
        );
      }),
    );
    addTearDown(api.close);
    addTearDown(api.session.dispose);
    final page = await DriverRepository(
      api,
    ).assignmentOptions(vehicles: true, search: 'No available match');
    expect(page.items, isEmpty);
  });
}
