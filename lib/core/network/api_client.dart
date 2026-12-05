import 'dart:async';
import 'dart:convert';

import 'package:file_selector/file_selector.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../../features/auth/state/session.dart';
import '../models/api_model.dart';
import 'runtime_api_url.dart';

const maxUploadBytes = 5 * 1024 * 1024;

class ApiException implements Exception {
  const ApiException(this.message, {this.status});
  final String message;
  final int? status;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({required this.session, http.Client? transport, String? baseUrl})
    : _transport = transport ?? http.Client(),
      _base = Uri.parse(
        baseUrl ??
            runtimeApiUrl ??
            const String.fromEnvironment(
              'API_BASE_URL',
              defaultValue: 'http://127.0.0.1:8080',
            ),
      );

  final AppSession session;
  final http.Client _transport;
  final Uri _base;
  Uri get baseUri => _base;

  Future<Json> get(String path, [Map<String, String> query = const {}]) async =>
      await request('GET', path, query: query) as Json;

  Future<PagedResult> page(String path, ListQuery query) async =>
      PagedResult.fromJson(await get(path, query.parameters));

  Future<Object?> request(
    String method,
    String path, {
    Json? body,
    Map<String, String> query = const {},
    bool authenticated = true,
  }) {
    final request = http.Request(method, _uri(path, query));
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    return _send(request, authenticated: authenticated);
  }

  Future<Json> upload(
    String method,
    String path,
    XFile file, {
    Json? metadata,
    int maxBytes = maxUploadBytes,
    Map<String, String> query = const {},
  }) async {
    if (await file.length() > maxBytes) {
      throw ApiException(
        'Choose a file no larger than ${maxBytes ~/ 1048576} MB.',
      );
    }
    final request = http.MultipartRequest(method, _uri(path, query));
    request.files.add(
      http.MultipartFile.fromBytes(
        'file',
        await file.readAsBytes(),
        filename: file.name,
      ),
    );
    if (metadata != null) {
      request.files.add(
        http.MultipartFile.fromString(
          'metadata',
          jsonEncode(metadata),
          contentType: MediaType('application', 'json'),
        ),
      );
    }
    return await _send(request) as Json;
  }

  Uri _uri(String path, Map<String, String> query) => _base.replace(
    path: '${_base.path.replaceFirst(RegExp(r'/$'), '')}$path',
    queryParameters: query.isEmpty ? null : query,
  );

  Future<Object?> _send(
    http.BaseRequest request, {
    bool authenticated = true,
  }) async {
    request.headers['Accept'] = 'application/json';
    final token = session.token;
    if (authenticated && token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    final http.Response response;
    try {
      response = await (() async {
        final streamed = await _transport.send(request);
        return http.Response.fromStream(streamed);
      })().timeout(const Duration(seconds: 50));
    } on TimeoutException {
      throw const ApiException(
        'The server took too long to respond. Try again.',
      );
    } on http.ClientException {
      throw const ApiException(
        'Could not reach the fleet server. Check your connection.',
      );
    }

    Json? envelope;
    if (response.bodyBytes.isNotEmpty) {
      try {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        if (decoded is Json) envelope = decoded;
      } on FormatException {
        // An HTTP gateway can return a plain-text or HTML error.
      }
    }
    if (response.statusCode >= 400) {
      if (response.statusCode == 401 &&
          authenticated &&
          session.token == token) {
        session.close();
      }
      final details = envelope?['data'];
      final fields = details is List
          ? details
                .whereType<Json>()
                .map(
                  (field) => '${field.text('field')} ${field.text('message')}',
                )
                .join(' · ')
          : '';
      final headline =
          envelope?['message']?.toString() ??
          (response.statusCode == 413
              ? 'The uploaded file is too large.'
              : 'Request failed (${response.statusCode}).');
      throw ApiException(
        fields.isEmpty ? headline : '$headline $fields',
        status: response.statusCode,
      );
    }
    if (response.statusCode == 204 || response.bodyBytes.isEmpty) return null;
    if (envelope == null) {
      throw const ApiException('The server returned an unexpected response.');
    }
    return envelope.containsKey('statusCode') ? envelope['data'] : envelope;
  }

  void close() => _transport.close();
}
