import 'package:file_selector/file_selector.dart';

import '../../../core/models/api_model.dart';
import '../../../core/network/api_client.dart';

class DocumentRepository {
  DocumentRepository(this.api);
  final ApiClient api;

  String _path(int vehicle) => '/api/vehicles/$vehicle/documents';

  Future<Json> get(int vehicle, String id) => api.get('${_path(vehicle)}/$id');
  Future<PagedResult> list(
    ListQuery query, {
    int? vehicle,
    bool alertsOnly = false,
  }) async {
    if (alertsOnly) {
      return PagedResult.fromJson(
        await api.get('/api/documents', {
          ...query.parameters,
          'attention': 'true',
        }),
      );
    }
    return api.page(vehicle == null ? '/api/documents' : _path(vehicle), query);
  }

  Future<Json> scan(XFile file, {String? type, int? vehicle}) => api.upload(
    'POST',
    vehicle == null ? '/api/documents/scan' : '${_path(vehicle)}/scan',
    file,
    query: {'type': ?type},
  );

  Future<void> upload(
    int vehicle,
    XFile file,
    Json data, {
    String? uploadId,
  }) async => api.upload(
    'POST',
    _path(vehicle),
    file,
    metadata: data,
    query: {'uploadId': ?uploadId},
  );

  Future<void> update(int vehicle, String id, int version, Json data) async =>
      api.request(
        'PUT',
        '${_path(vehicle)}/$id',
        body: data,
        query: {'version': '$version'},
      );

  Future<void> delete(int vehicle, String id) async =>
      api.request('DELETE', '${_path(vehicle)}/$id');

  Future<Uri> download(int vehicle, String id) async =>
      Uri.parse((await api.get('${_path(vehicle)}/$id/download')).text('url'));
}
