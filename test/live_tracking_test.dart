import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:stark_vms_frontend/features/live_vehicles/sse_client.dart';

void main() {
  test(
    'browser-safe SSE request accepts numeric and string vehicle IDs',
    () async {
      final url = Uri.parse('http://localhost:8080/api/tracking/stream');
      final client = SseClient(
        url: url,
        tokenProvider: () async => 'fixture-token',
        createClient: () => MockClient((request) async {
          expect(request.url, url);
          expect(request.headers['Accept'], 'text/event-stream');
          expect(request.headers['Authorization'], 'Bearer fixture-token');
          expect(request.headers.containsKey('Cache-Control'), isFalse);
          return http.Response(
            ': ping\n\nevent: positions\ndata: [\n'
            'data: {"trackerId":1,"vehicleId":42,"vehicleNumber":"DEMO-42",'
            '"lat":23.75,"lng":90.4,"speedKmh":16.0,"online":true,'
            '"runtimeToday":"00:03:00","idleToday":"00:00:20"},\n'
            'data: {"trackerId":2,"vehicleId":"legacy-id","vehicleNumber":"DEMO-43"}]\n\n',
            200,
            headers: {'content-type': 'text/event-stream'},
          );
        }),
      );
      addTearDown(client.dispose);

      final positions = await client.connect().first;
      expect(positions.map((position) => position.vehicleId), [
        '42',
        'legacy-id',
      ]);
      expect(positions.first.online, isTrue);
      expect(positions.first.speedKmh, 16);
      expect(positions.first.runtimeToday, '00:03:00');
      expect(positions.first.idleToday, '00:00:20');
    },
  );
}
