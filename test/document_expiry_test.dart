import 'package:flutter_test/flutter_test.dart';
import 'package:stark_vms_frontend/features/documents/widgets/document_records.dart';

void main() {
  test(
    'document expiry distinguishes expired, upcoming, and missing dates',
    () {
      final dhaka = DateTime.now().toUtc().add(const Duration(hours: 6));
      final today = DateTime.utc(dhaka.year, dhaka.month, dhaka.day);
      String dateIn(int days) =>
          today.add(Duration(days: days)).toIso8601String().split('T').first;

      expect(documentExpiryStatus({'expiryDate': dateIn(-1)}), 'EXPIRED');
      expect(documentExpiryStatus({'expiryDate': dateIn(0)}), 'EXPIRING_SOON');
      expect(documentExpiryStatus({'expiryDate': dateIn(31)}), 'VALID');
      expect(documentExpiryStatus({}), 'NO_EXPIRY');
    },
  );
}
