import 'package:file_selector/file_selector.dart';

import '../../../core/models/api_model.dart';
import '../../../components/shared/fleet_files.dart';
import '../../../core/network/api_client.dart';

class DriverRepository {
  DriverRepository(this.api);
  final ApiClient api;

  Future<PagedResult> list(ListQuery query) => api.page('/api/drivers', query);
  Future<Json> get(int driver) => api.get('/api/drivers/$driver');
  Future<Json?> currentAssignment(int vehicle) async =>
      await api.request('GET', '/api/vehicles/$vehicle/driver') as Json?;
  Future<PagedResult> driverHistory(int driver, ListQuery query) =>
      api.page('/api/drivers/$driver/assignments', query);
  Future<PagedResult> vehicleHistory(int vehicle, ListQuery query) =>
      api.page('/api/vehicles/$vehicle/drivers', query);

  Future<Json> save(int? id, Json data) async =>
      await api.request(
            id == null ? 'POST' : 'PUT',
            id == null ? '/api/drivers' : '/api/drivers/$id',
            body: data,
          )
          as Json;

  Future<void> setStatus(int id, String status) async =>
      api.request('PATCH', '/api/drivers/$id/status', body: {'status': status});

  Future<void> delete(int id) async =>
      api.request('DELETE', '/api/drivers/$id');

  Future<PagedResult> assignmentOptions({
    required bool vehicles,
    required String search,
  }) => api.page(
    '/api/drivers/assignment-options/${vehicles ? 'vehicles' : 'drivers'}',
    ListQuery(page: 0, size: 20, sort: '', search: search, filters: const {}),
  );

  Future<void> assign(
    int vehicle,
    int driver,
    String? note, {
    bool requireUnassignedVehicle = false,
  }) async => api.request(
    'PUT',
    '/api/vehicles/$vehicle/driver',
    body: {
      'driverId': driver,
      'note': note,
      if (requireUnassignedVehicle) 'requireUnassignedVehicle': true,
    },
  );

  Future<void> unassign(int vehicle) async =>
      api.request('DELETE', '/api/vehicles/$vehicle/driver');

  Future<void> upload(int driver, String type, XFile file) async => api.upload(
    'PUT',
    '/api/drivers/$driver/files/$type',
    file,
    maxBytes: type == 'PHOTO' ? maxPhotoBytes : maxUploadBytes,
  );

  Future<Uri> download(int driver, String type) async => Uri.parse(
    (await api.get('/api/drivers/$driver/files/$type')).text('url'),
  );
}
