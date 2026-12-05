import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

import 'live_position.dart';

enum SseFailure { unauthorized, forbidden, unavailable }

class SseClient {
  SseClient({
    required this.url,
    required this.tokenProvider,
    this.createClient = http.Client.new,
  });

  final Uri url;
  final Future<String?> Function() tokenProvider;
  final http.Client Function() createClient;
  http.Client? _client;
  bool _closed = false;

  void dispose() {
    _closed = true;
    _client?.close();
    _client = null;
  }

  Stream<List<LivePosition>> connect() {
    late final StreamController<List<LivePosition>> controller;
    controller = StreamController<List<LivePosition>>(
      onListen: () => unawaited(_run(controller)),
      onCancel: () async {
        dispose();
      },
    );
    return controller.stream;
  }

  Future<void> _run(StreamController<List<LivePosition>> controller) async {
    var delay = 2;
    while (!_closed && !controller.isClosed) {
      final client = createClient();
      _client = client;
      try {
        final token = await tokenProvider();
        final request = http.Request('GET', url)
          ..headers['Accept'] = 'text/event-stream';
        if (token != null && token.isNotEmpty) {
          request.headers['Authorization'] = 'Bearer $token';
        }
        final response = await client
            .send(request)
            .timeout(const Duration(seconds: 15));
        if (response.statusCode == 401 || response.statusCode == 403) {
          if (!controller.isClosed) {
            controller.addError(
              response.statusCode == 401
                  ? SseFailure.unauthorized
                  : SseFailure.forbidden,
            );
          }
          await controller.close();
          return;
        }
        if (response.statusCode != 200) {
          throw http.ClientException(
            'SSE returned HTTP ${response.statusCode}',
            url,
          );
        }
        delay = 2;
        var event = '';
        final data = StringBuffer();
        await for (final line
            in response.stream
                .timeout(const Duration(seconds: 45))
                .transform(utf8.decoder)
                .transform(const LineSplitter())) {
          if (line.isEmpty) {
            if (!_closed && !controller.isClosed) {
              if (event == 'positions' && data.isNotEmpty) {
                try {
                  final decoded = jsonDecode(data.toString()) as List<dynamic>;
                  controller.add(
                    decoded
                        .map(
                          (item) => LivePosition.fromJson(
                            item as Map<String, dynamic>,
                          ),
                        )
                        .toList(growable: false),
                  );
                } on FormatException {
                  controller.addError(SseFailure.unavailable);
                } on TypeError {
                  controller.addError(SseFailure.unavailable);
                }
              } else if (event == 'unavailable') {
                controller.addError(SseFailure.unavailable);
              }
            }
            event = '';
            data.clear();
          } else if (line.startsWith('event:')) {
            event = line.substring(6).trim();
          } else if (line.startsWith('data:')) {
            if (data.isNotEmpty) data.write('\n');
            data.write(line.substring(5).trimLeft());
          }
        }
        if (!_closed && !controller.isClosed) {
          controller.addError(SseFailure.unavailable);
        }
      } on Exception {
        if (!_closed && !controller.isClosed) {
          controller.addError(SseFailure.unavailable);
        }
      } finally {
        client.close();
        if (identical(_client, client)) _client = null;
      }
      if (_closed || controller.isClosed) break;
      await Future<void>.delayed(Duration(seconds: delay));
      delay = min(delay * 2, 15);
    }
    if (!controller.isClosed) await controller.close();
  }
}
