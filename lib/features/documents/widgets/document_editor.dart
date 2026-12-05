import 'package:flutter/material.dart';

import '../../../components/shared/record_editor.dart';
import '../../../core/models/api_model.dart';
import '../data/document_repository.dart';

const documentTypes = {
  'REGISTRATION_CERTIFICATE': 'Registration certificate',
  'TAX_TOKEN': 'Tax token',
  'INSURANCE': 'Insurance',
  'FITNESS_CERTIFICATE': 'Fitness certificate',
  'ROUTE_PERMIT': 'Route permit',
  'OTHER': 'Other',
};

const documentDetailsFields = [
  EditField('documentNumber', 'Document number', limit: 64),
  EditField('vehicleRegistrationNumber', 'Registration number', limit: 64),
  EditField('issueDate', 'Issue date', kind: EditKind.date),
  EditField('expiryDate', 'Expiry date', kind: EditKind.date),
];

Future<bool> editDocument(
  BuildContext context,
  DocumentRepository repository,
  int vehicle, {
  required Json existing,
}) => editRecord(
  context,
  title: 'Edit document details',
  successMessage: 'Document updated.',
  initial: existing,
  fields: [
    const EditField(
      'type',
      'Document type',
      choices: documentTypes,
      required: true,
    ),
    ...documentDetailsFields,
  ],
  submit: 'Confirm and save',
  save: (data) => repository.update(
    vehicle,
    existing.text('id'),
    existing.number('version'),
    {...data, 'confirmed': true},
  ),
);
