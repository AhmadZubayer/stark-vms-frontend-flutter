import '../../../core/models/api_model.dart';
import '../../../core/network/api_client.dart';

class MaintenanceRepository {
  MaintenanceRepository(this.api);
  final ApiClient api;

  Future<Json> get(int id) => api.get('/api/maintenance/$id');

  Future<PagedResult> list(ListQuery query, {int? vehicle}) => api.page(
    vehicle == null ? '/api/maintenance' : '/api/vehicles/$vehicle/maintenance',
    query,
  );

  Future<void> create(
    int vehicle,
    Json data, {
    required bool completed,
  }) async => api.request(
    'POST',
    '/api/vehicles/$vehicle/maintenance${completed ? '/completed' : ''}',
    body: data,
  );

  Future<void> update(int id, Json data) async =>
      api.request('PUT', '/api/maintenance/$id', body: data);
  Future<void> complete(int id) async =>
      api.request('PATCH', '/api/maintenance/$id/complete');
  Future<void> cancel(int id) async =>
      api.request('PATCH', '/api/maintenance/$id/cancel');
  Future<void> delete(int id) async =>
      api.request('DELETE', '/api/maintenance/$id');
}
