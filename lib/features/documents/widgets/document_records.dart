import 'package:flutter/material.dart';

import '../../../components/shared/editor_panel.dart';
import '../../../components/shared/fleet_table.dart';
import '../../../components/shared/paged_list.dart';
import '../../../components/shared/record_card.dart';
import '../../../components/shared/record_details_panel.dart';
import '../../../components/shared/document_viewer.dart';
import '../../../core/models/api_model.dart';
import '../../../core/network/fleet_scope.dart';
import '../../vehicles/data/vehicle_repository.dart';
import '../data/document_repository.dart';
import 'document_editor.dart';
import 'document_upload_panel.dart';

const expiryOptions = {
  'EXPIRED': 'Expired',
  'EXPIRING_SOON': 'Expiring soon',
  'VALID': 'Valid',
  'NO_EXPIRY': 'No expiry date',
};

class DocumentRecords extends StatefulWidget {
  const DocumentRecords({
    super.key,
    this.vehicleId,
    this.expiry,
    this.alertsOnly = false,
    this.onChanged,
  });
  final bool alertsOnly;
  final VoidCallback? onChanged;
  final int? vehicleId;
  final String? expiry;
  @override
  State<DocumentRecords> createState() => DocumentRecordsState();
}

class DocumentRecordsState extends State<DocumentRecords> {
  final _list = GlobalKey<PagedListState>();

  Future<void> upload() async {
    final repository = DocumentRepository(FleetScope.of(context));
    await openDocumentUpload(
      context,
      repository: repository,
      vehicles: VehicleRepository(repository.api),
      vehicleId: widget.vehicleId,
      onSaved: () {
        if (mounted) {
          _list.currentState?.refresh(resetPage: true);
          widget.onChanged?.call();
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final repository = DocumentRepository(FleetScope.of(context));
    final knownExpiry =
        widget.expiry != null && expiryOptions.containsKey(widget.expiry);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!widget.alertsOnly && widget.vehicleId != null)
          FilledButton.icon(
            onPressed: () => runAction(context, () => upload()),
            icon: const Icon(Icons.upload_file, size: 18),
            label: const Text('Upload document'),
          ),
        if (!widget.alertsOnly && widget.vehicleId != null)
          const SizedBox(height: 10),
        PagedList(
          key: _list,
          fetch: (query) => repository.list(
            query,
            vehicle: widget.vehicleId,
            alertsOnly: widget.alertsOnly,
          ),
          searchHint: widget.vehicleId == null
              ? 'Vehicle or document number'
              : null,
          filters: [
            if (widget.vehicleId == null) ...[
              ListFilter('type', 'Document type', documentTypes),
              ListFilter(
                'expiry',
                'Expiry',
                widget.alertsOnly
                    ? const {
                        'EXPIRED': 'Expired',
                        'EXPIRING_SOON': 'Expiring soon',
                      }
                    : expiryOptions,
              ),
            ],
          ],
          initialFilters: {if (knownExpiry) 'expiry': widget.expiry!},
          sort: const {
            'expiryDate,asc': 'Earliest expiry',
            'expiryDate,desc': 'Latest expiry',
            'createdAt,desc': 'Newest upload',
            'type,asc': 'Document type',
          },
          empty: widget.alertsOnly
              ? 'No expiry alerts.'
              : 'No documents found.',
          resultsBuilder: (context, rows, refresh) => FleetTable(
            key: const ValueKey('documents-table'),
            rows: rows,
            minimumWidth: 700,
            columns: [
              FleetColumn(
                'ID',
                (row) => fleetCell(_document(row).text('id'), maxWidth: 82),
              ),
              if (widget.vehicleId == null)
                FleetColumn(
                  'Vehicle',
                  (row) => fleetCell(row.text('vehicleNumber')),
                ),
              FleetColumn(
                'Document type',
                (row) => fleetCell(_title(_document(row))),
              ),
              FleetColumn(
                'Document no.',
                (row) => fleetCell(_document(row).text('documentNumber')),
              ),
              FleetColumn(
                'Expiry date',
                (row) => fleetCell(_document(row).text('expiryDate')),
              ),
              FleetColumn('Expiry', (row) => StatusBadge(_status(row))),
            ],
            onOpen: (row) => showEditorPanel<void>(
              context,
              (_) => _DocumentDetails(
                repository,
                _document(row),
                row.text('vehicleNumber'),
                _status(row),
                () {
                  if (mounted) {
                    refresh();
                    widget.onChanged?.call();
                  }
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

Json _document(Json row) =>
    row['document'] is Json ? row.object('document') : row;
String _status(Json row) =>
    row['expiryStatus']?.toString() ?? documentExpiryStatus(_document(row));
String _title(Json document) =>
    documentTypes[document.text('type')] ?? readable(document.text('type'));

class _DocumentDetails extends StatefulWidget {
  const _DocumentDetails(
    this.repository,
    this.initial,
    this.vehicleNumber,
    this.initialExpiry,
    this.onChanged,
  );
  final DocumentRepository repository;
  final Json initial;
  final String vehicleNumber;
  final String initialExpiry;
  final VoidCallback onChanged;

  @override
  State<_DocumentDetails> createState() => _DocumentDetailsState();
}

class _DocumentDetailsState extends State<_DocumentDetails> {
  late Json _row = widget.initial;
  late String _expiry = widget.initialExpiry;
  int get _vehicle => _row.number('vehicleId');
  String get _id => _row.text('id');

  @override
  Widget build(BuildContext context) {
    final repository = widget.repository;
    return RecordDetailsPanel(
      title: _title(_row),
      subtitle: [
        if (widget.vehicleNumber.isNotEmpty)
          widget.vehicleNumber
        else
          'Vehicle #$_vehicle',
        _row.text('documentNumber'),
      ].where((value) => value.isNotEmpty).join(' · '),
      status: StatusBadge(_expiry, showDot: true),
      actions: [
        DetailAction('Delete', (context) async {
          if (!await confirmAction(
            context,
            'Delete this document?',
            'Delete',
          )) {
            return;
          }
          await repository.delete(_vehicle, _id);
          if (!context.mounted) return;
          showToast(context, 'Document deleted.');
          widget.onChanged();
          Navigator.pop(context);
        }, destructive: true),
        DetailAction(
          'View document',
          (context) => showDocumentViewer(
            context,
            title: _title(_row),
            sign: () => repository.download(_vehicle, _id),
            pdf:
                _row.text('contentType') == 'application/pdf' ||
                _row.text('originalFilename').toLowerCase().endsWith('.pdf'),
          ),
        ),
        DetailAction('Update details', (context) async {
          if (!await editDocument(
            context,
            repository,
            _vehicle,
            existing: _row,
          )) {
            return;
          }
          final updated = await repository.get(_vehicle, _id);
          if (mounted) {
            setState(() {
              _row = updated;
              _expiry = documentExpiryStatus(updated);
            });
            widget.onChanged();
          }
        }, primary: true),
      ],
      child: RecordDetails({
        'ID': _id,
        'Vehicle': widget.vehicleNumber.isEmpty
            ? _vehicle
            : widget.vehicleNumber,
        'Document type': _title(_row),
        'Document number': _row.text('documentNumber'),
        'Registration number': _row.text('vehicleRegistrationNumber'),
        'Issue date': _row.text('issueDate'),
        'Expiry date': _row.text('expiryDate'),
        'Expiry': StatusBadge(_expiry),
        'Original file': _row.text('originalFilename'),
        'File size (bytes)': _row['fileSizeBytes'],
      }),
    );
  }
}

String documentExpiryStatus(Json record) {
  final date = DateTime.tryParse(record.text('expiryDate'));
  if (date == null) return 'NO_EXPIRY';
  final dhaka = DateTime.now().toUtc().add(const Duration(hours: 6));
  final today = DateTime.utc(dhaka.year, dhaka.month, dhaka.day);
  final expiry = DateTime.utc(date.year, date.month, date.day);
  if (expiry.isBefore(today)) return 'EXPIRED';
  return expiry.isAfter(today.add(const Duration(days: 30)))
      ? 'VALID'
      : 'EXPIRING_SOON';
}
