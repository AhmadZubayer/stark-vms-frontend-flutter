import 'package:flutter/material.dart';

import '../../../components/shared/record_card.dart';
import '../../../components/shared/attachment_fields.dart';
import '../../../components/shared/fleet_files.dart';
import '../../../core/network/api_client.dart';
import '../../../components/shared/record_editor.dart';
import '../../../components/shared/record_picker.dart';
import '../../../core/models/api_model.dart';
import '../../../core/network/fleet_scope.dart';
import '../../vehicles/widgets/vehicle_editor.dart';
import '../data/driver_repository.dart';

final driverStatuses = optionsOf(['ACTIVE', 'INACTIVE']);
final _licenses = optionsOf([
  'MOTORCYCLE',
  'LIGHT',
  'MEDIUM',
  'HEAVY',
  'PROFESSIONAL',
]);

Future<bool> editDriver(
  BuildContext context,
  DriverRepository repo, {
  Json? existing,
}) async {
  final pending = PendingAttachments();
  int? id = existing?.number('id');
  final saved = await editRecord(
    context,
    title: existing == null ? 'Add driver' : 'Edit driver',
    successMessage: existing == null ? 'Driver added.' : 'Driver updated.',
    initial: existing ?? const {'licenseType': 'LIGHT'},
    fields: [
      const EditField('fullName', 'Full name', required: true, limit: 150),
      const EditField('phone', 'Phone', required: true, limit: 20),
      const EditField('email', 'Email', email: true, limit: 150),
      const EditField(
        'licenseNumber',
        'License number',
        required: true,
        limit: 50,
      ),
      EditField(
        'licenseType',
        'License type',
        choices: _licenses,
        required: true,
      ),
      const EditField(
        'licenseExpiryDate',
        'License expiry',
        kind: EditKind.date,
        required: true,
      ),
      const EditField('nidNumber', 'National ID number', limit: 50),
      const EditField('dateOfBirth', 'Date of birth', kind: EditKind.date),
      const EditField('address', 'Address', kind: EditKind.notes),
    ],
    trailing: existing == null
        ? (enabled) => AttachmentFields(
            enabled: enabled,
            pending: pending,
            fields: const [
              (type: 'PHOTO', label: 'Driver photo', kind: FleetFileKind.photo),
              (
                type: 'NID_DOCUMENT',
                label: 'National ID',
                kind: FleetFileKind.pdf,
              ),
              (
                type: 'LICENSE_DOCUMENT',
                label: 'License',
                kind: FleetFileKind.pdf,
              ),
            ],
          )
        : null,
    save: (data) async {
      if (pending.picking) {
        throw const ApiException('Wait for the file picker to finish.');
      }
      final record = await repo.save(id, data);
      id = record.number('id');
      try {
        await pending.save((type, file, _) => repo.upload(id!, type, file));
      } catch (error) {
        throw ApiException(
          'Driver details saved. Retry to upload the remaining files. $error',
        );
      }
    },
  );
  return saved || (existing == null && id != null);
}

Future<bool> assignDriver(
  BuildContext context, {
  int? vehicleId,
  int? driverId,
}) async {
  final repo = DriverRepository(FleetScope.of(context));
  final vehicle = vehicleId ?? (await selectVehicle(context))?.number('id');
  if (vehicle == null || !context.mounted) return false;
  final driver =
      driverId ??
      (await pickRecord(
        context,
        title: 'Choose an active driver',
        hint: 'Name, phone or license',
        fetch: (query) => repo.list(
          ListQuery(
            page: query.page,
            size: query.size,
            sort: query.sort,
            search: query.search,
            filters: {'status': 'ACTIVE'},
          ),
        ),
        sort: 'fullName,asc',
        name: (row) => row.text('fullName'),
      ))?.number('id');
  if (driver == null || !context.mounted) return false;
  return editRecord(
    context,
    title: 'Confirm driver assignment',
    successMessage: 'Driver assigned.',
    submit: 'Assign driver',
    fields: const [
      EditField('note', 'Assignment note', kind: EditKind.notes, limit: 255),
    ],
    save: (data) => repo.assign(vehicle, driver, data['note'] as String?),
  );
}
