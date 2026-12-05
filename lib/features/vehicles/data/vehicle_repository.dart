import 'package:file_selector/file_selector.dart';

import '../../../components/shared/fleet_files.dart';
import '../../../core/models/api_model.dart';
import '../../../core/network/api_client.dart';

class VehicleRepository {
  VehicleRepository(this.api);
  final ApiClient api;

  Future<PagedResult> list(ListQuery query) => api.page('/api/vehicles', query);
  Future<Json> get(int id) => api.get('/api/vehicles/$id');
  Future<Json> save(int? id, Json data) async =>
      await api.request(
            id == null ? 'POST' : 'PUT',
            id == null ? '/api/vehicles' : '/api/vehicles/$id',
            body: data,
          )
          as Json;

  Future<void> uploadPhoto(int id, XFile file) async {
    await api.upload(
      'PUT',
      '/api/vehicles/$id/photo',
      file,
      maxBytes: maxPhotoBytes,
    );
  }

  Future<Uri> photo(int id) async =>
      Uri.parse((await api.get('/api/vehicles/$id/photo')).text('url'));

  Future<void> delete(int id) async =>
      api.request('DELETE', '/api/vehicles/$id');
}
