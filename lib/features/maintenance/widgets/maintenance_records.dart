import 'package:flutter/material.dart';

import '../../../components/shared/editor_panel.dart';
import '../../../components/shared/fleet_table.dart';
import '../../../components/shared/paged_list.dart';
import '../../../components/shared/record_card.dart';
import '../../../components/shared/record_details_panel.dart';
import '../../../components/shared/record_editor.dart';
import '../../../core/models/api_model.dart';
import '../../../core/network/fleet_scope.dart';
import '../../vehicles/data/vehicle_repository.dart';
import '../../vehicles/widgets/inline_vehicle_picker.dart';
import '../../../core/network/api_client.dart';
import '../data/maintenance_repository.dart';

final _types = optionsOf([
  'OIL_CHANGE',
  'TIRE_CHANGE',
  'BRAKE_SERVICE',
  'ENGINE_REPAIR',
  'BATTERY_REPLACEMENT',
  'GENERAL_SERVICE',
  'INSPECTION',
  'OTHER',
]);
final _statuses = optionsOf([
  'SCHEDULED',
  'IN_PROGRESS',
  'COMPLETED',
  'CANCELLED',
]);

String _type(Json row) =>
    _types[row.text('type')] ?? readable(row.text('type'));
String? _cost(Json row) => (row['cost'] as num?)?.toStringAsFixed(2);

Future<bool> _edit(
  BuildContext context,
  MaintenanceRepository repo, {
  required int? vehicle,
  Json? existing,
}) {
  var selected = vehicle;
  String? selectedNumber;
  final vehicles = VehicleRepository(repo.api);
  return editRecord(
    context,
    leading: vehicle == null
        ? (enabled) => StatefulBuilder(
            builder: (context, setPickerState) {
              return InlineVehiclePicker(
                repository: vehicles,
                enabled: enabled,
                selectedId: selected,
                selectedNumber: selectedNumber,
                onSelected: (row) => setPickerState(() {
                  selected = row.number('id');
                  selectedNumber = row.text('vehicleNumber');
                }),
              );
            },
          )
        : null,
    title: existing == null ? 'Add maintenance' : 'Edit maintenance',
    successMessage: existing == null
        ? 'Maintenance record added.'
        : 'Maintenance record updated.',
    initial:
        existing ?? const {'entry': 'scheduled', 'type': 'GENERAL_SERVICE'},
    fields: [
      if (existing == null)
        const EditField(
          'entry',
          'Record type',
          required: true,
          choices: {
            'scheduled': 'Schedule maintenance',
            'completed': 'Record completed service',
          },
        ),
      const EditField(
        'maintenanceDate',
        'Service date',
        kind: EditKind.date,
        required: true,
      ),
      EditField('type', 'Maintenance type', choices: _types, required: true),
      const EditField('cost', 'Cost', kind: EditKind.money, required: true),
      const EditField('vendorName', 'Workshop or vendor', limit: 150),
      const EditField('notes', 'Notes', kind: EditKind.notes),
    ],
    save: (data) {
      final vehicle = selected;
      if (vehicle == null) throw const ApiException('Select a vehicle.');
      final completed = data.remove('entry') == 'completed';
      return existing == null
          ? repo.create(vehicle, data, completed: completed)
          : repo.update(existing.number('id'), data);
    },
  );
}

class MaintenanceRecords extends StatefulWidget {
  const MaintenanceRecords({
    super.key,
    this.vehicleId,
    this.status,
    this.onVehicleChanged,
  });
  final String? status;
  final int? vehicleId;
  final VoidCallback? onVehicleChanged;

  @override
  State<MaintenanceRecords> createState() => MaintenanceRecordsState();
}

class MaintenanceRecordsState extends State<MaintenanceRecords> {
  final _list = GlobalKey<PagedListState>();

  void _changed({bool resetPage = false}) {
    if (!mounted) return;
    _list.currentState?.refresh(resetPage: resetPage);
    widget.onVehicleChanged?.call();
  }

  Future<void> createRecord() async {
    final repo = MaintenanceRepository(FleetScope.of(context));
    if (await _edit(context, repo, vehicle: widget.vehicleId)) {
      _changed(resetPage: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repository = MaintenanceRepository(FleetScope.of(context));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.vehicleId != null)
          FilledButton.icon(
            onPressed: () => runAction(context, () => createRecord()),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add maintenance'),
          ),
        if (widget.vehicleId != null) const SizedBox(height: 10),
        PagedList(
          key: _list,
          fetch: (query) => repository.list(query, vehicle: widget.vehicleId),
          searchHint: widget.vehicleId == null
              ? 'Vehicle number or workshop'
              : null,
          filters: [
            if (widget.vehicleId == null)
              ListFilter('status', 'Status', _statuses),
          ],
          initialFilters: {
            if (_statuses.containsKey(widget.status)) 'status': widget.status!,
          },
          sort: const {
            'maintenanceDate,desc': 'Latest service first',
            'maintenanceDate,asc': 'Earliest service first',
            'cost,desc': 'Highest cost',
            'cost,asc': 'Lowest cost',
            'status,asc': 'Status',
          },
          empty: 'No maintenance records found.',
          resultsBuilder: (context, rows, _) => FleetTable(
            key: const ValueKey('maintenance-table'),
            rows: rows,
            minimumWidth: 715,
            columns: [
              FleetColumn('ID', (row) => fleetCell(row['id']), numeric: true),
              if (widget.vehicleId == null)
                FleetColumn(
                  'Vehicle',
                  (row) => fleetCell(row.text('vehicleNumber')),
                ),
              FleetColumn('Type', (row) => fleetCell(_type(row))),
              FleetColumn(
                'Service date',
                (row) => fleetCell(row.text('maintenanceDate')),
              ),
              FleetColumn(
                'Workshop',
                (row) => fleetCell(row.text('vendorName')),
              ),
              FleetColumn(
                'Cost',
                (row) => fleetCell(_cost(row)),
                numeric: true,
              ),
              FleetColumn('Status', (row) => StatusBadge(row.text('status'))),
            ],
            onOpen: (row) => showEditorPanel<void>(
              context,
              (_) => _MaintenanceDetails(repository, row, _changed),
            ),
          ),
        ),
      ],
    );
  }
}

class _MaintenanceDetails extends StatefulWidget {
  const _MaintenanceDetails(this.repository, this.initial, this.onChanged);
  final MaintenanceRepository repository;
  final Json initial;
  final VoidCallback onChanged;

  @override
  State<_MaintenanceDetails> createState() => _MaintenanceDetailsState();
}

class _MaintenanceDetailsState extends State<_MaintenanceDetails> {
  late Json _row = widget.initial;
  int get _id => _row.number('id');

  Future<void> _refresh() async {
    final latest = await widget.repository.get(_id);
    if (mounted) {
      setState(() => _row = latest);
      widget.onChanged();
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = _row.text('status');
    final repository = widget.repository;
    return RecordDetailsPanel(
      title: _type(_row),
      subtitle: [
        _row.text('vehicleNumber'),
        _row.text('maintenanceDate'),
      ].where((value) => value.isNotEmpty).join(' · '),
      status: StatusBadge(status, showDot: true),
      actions: [
        if (status != 'IN_PROGRESS')
          DetailAction('Delete', (context) async {
            if (!await confirmAction(
              context,
              'Delete this maintenance record?',
              'Delete',
            )) {
              return;
            }
            await repository.delete(_id);
            if (!context.mounted) return;
            showToast(context, 'Maintenance record deleted.');
            widget.onChanged();
            Navigator.pop(context);
          }, destructive: true),
        if (status == 'IN_PROGRESS' || status == 'SCHEDULED')
          DetailAction('Cancel maintenance', (context) async {
            if (!await confirmAction(
              context,
              'Cancel this maintenance record?',
              'Cancel maintenance',
            )) {
              return;
            }
            await repository.cancel(_id);
            if (context.mounted) showToast(context, 'Maintenance cancelled.');
            await _refresh();
          }),
        if (status == 'IN_PROGRESS')
          DetailAction('Mark completed', (context) async {
            if (!await confirmAction(
              context,
              'Complete this maintenance record?',
              'Complete',
            )) {
              return;
            }
            await repository.complete(_id);
            if (context.mounted) {
              showToast(context, 'Maintenance marked complete.');
            }
            await _refresh();
          }, primary: true),
        if (status == 'SCHEDULED')
          DetailAction('Update details', (context) async {
            if (await _edit(
              context,
              repository,
              vehicle: _row.number('vehicleId'),
              existing: _row,
            )) {
              await _refresh();
            }
          }, primary: true),
      ],
      child: RecordDetails({
        'ID': _id,
        'Vehicle': _row.text('vehicleNumber'),
        'Type': _type(_row),
        'Service date': _row.text('maintenanceDate'),
        'Workshop or vendor': _row.text('vendorName'),
        'Cost': _cost(_row),
        'Status': StatusBadge(status),
        'Notes': _row.text('notes'),
      }),
    );
  }
}
