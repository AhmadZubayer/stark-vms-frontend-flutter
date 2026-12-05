import 'package:flutter/material.dart';
import 'package:file_selector/file_selector.dart';

import '../../../components/shared/record_card.dart';
import '../../../components/shared/attachment_fields.dart';
import '../../../components/shared/fleet_files.dart';
import '../../../core/network/api_client.dart';
import '../../../components/shared/record_editor.dart';
import '../../../components/shared/record_picker.dart';
import '../../../core/models/api_model.dart';
import '../../../core/network/fleet_scope.dart';
import '../data/vehicle_repository.dart';
import '../../documents/data/document_repository.dart';
import 'vehicle_document_attachments.dart';

final vehicleStatuses = optionsOf([
  'ACTIVE',
  'INACTIVE',
  'MAINTENANCE',
  'RETIRED',
]);
final _vehicleTypes = optionsOf([
  'CAR',
  'SEDAN',
  'SUV',
  'HATCHBACK',
  'PICKUP',
  'VAN',
  'BUS',
  'TRUCK',
  'MOTORCYCLE',
  'OTHER',
]);

Future<bool> editVehicle(
  BuildContext context, {
  Json? vehicle,
  Future<XFile?> Function(FleetFileKind) pickFile = pickFleetFile,
}) async {
  final repo = VehicleRepository(FleetScope.of(context));
  final documents = DocumentRepository(repo.api);
  final pending = PendingAttachments();
  final review = VehicleAttachmentReview();
  int? id = vehicle?.number('id');
  final saved = await editRecord(
    context,
    title: vehicle == null ? 'Add vehicle' : 'Edit vehicle',
    successMessage: vehicle == null ? 'Vehicle added.' : 'Vehicle updated.',
    initial: vehicle ?? {'status': 'ACTIVE', 'type': 'CAR'},
    fields: [
      const EditField(
        'vehicleNumber',
        'Vehicle number',
        required: true,
        limit: 64,
      ),
      const EditField('brand', 'Brand', required: true, limit: 100),
      const EditField('company', 'Company', required: true, limit: 100),
      const EditField('model', 'Model', required: true, limit: 100),
      EditField('type', 'Type', choices: _vehicleTypes, required: true),
      EditField('status', 'Status', choices: vehicleStatuses, required: true),
    ],
    trailing: (enabled) => vehicle == null
        ? VehicleDocumentAttachments(
            pending: pending,
            review: review,
            repository: documents,
            pickFile: pickFile,
            enabled: enabled,
          )
        : AttachmentFields(
            enabled: enabled,
            pending: pending,
            pickFile: pickFile,
            fields: const [
              (
                type: 'PHOTO',
                label: 'Vehicle photo',
                kind: FleetFileKind.photo,
              ),
            ],
          ),
    save: (values) async {
      if (pending.picking) {
        throw const ApiException('Wait for the file picker to finish.');
      }
      review.validate(pending);
      final record = await repo.save(id, values);
      id = record.number('id');
      try {
        await pending.save(
          (type, file, uploadId) => type == 'PHOTO'
              ? repo.uploadPhoto(id!, file)
              : documents.upload(id!, file, {
                  ...review.details(uploadId),
                  'type': type,
                  'confirmed': true,
                }, uploadId: uploadId),
        );
      } catch (error) {
        throw ApiException(
          'Vehicle details saved. Retry to upload the remaining files. $error',
        );
      }
    },
  );
  return saved || (vehicle == null && id != null);
}

Future<Json?> selectVehicle(BuildContext context) {
  final repo = VehicleRepository(FleetScope.of(context));
  return pickRecord(
    context,
    title: 'Choose a vehicle',
    hint: 'Search vehicle number',
    fetch: repo.list,
    sort: 'vehicleNumber,asc',
    name: (row) => row.text('vehicleNumber'),
  );
}
