import 'package:flutter/material.dart';

import '../../../components/shared/editor_panel.dart';
import '../../../components/shared/document_viewer.dart';
import '../../../components/shared/record_card.dart';
import '../../../components/shared/record_details_panel.dart';
import '../../../core/models/api_model.dart';
import '../../../core/network/api_client.dart';
import '../../documents/widgets/document_records.dart';
import '../../documents/data/document_repository.dart';
import '../../maintenance/data/maintenance_repository.dart';
import '../../drivers/widgets/assignment_records.dart';
import '../../maintenance/widgets/maintenance_records.dart';
import '../data/vehicle_repository.dart';
import 'vehicle_editor.dart';

Future<void> showVehicleDetails(
  BuildContext context,
  VehicleRepository repository,
  Json row,
  VoidCallback onChanged,
) => showEditorPanel<void>(
  context,
  (_) => _VehicleDetails(repository, row, onChanged),
);

enum _VehicleTab { details, documents, maintenance, driver }

class _VehicleDetails extends StatefulWidget {
  const _VehicleDetails(this.repository, this.initial, this.onChanged);
  final VehicleRepository repository;
  final Json initial;
  final VoidCallback onChanged;

  @override
  State<_VehicleDetails> createState() => _VehicleDetailsState();
}

class _VehicleDetailsState extends State<_VehicleDetails> {
  late Json _vehicle = widget.initial;
  var _tab = _VehicleTab.details;
  Future<int>? _expired;
  Future<int>? _maintenanceCount;

  @override
  void initState() {
    super.initState();
    _expired = _countExpired();
    _maintenanceCount = _countMaintenance();
  }

  Future<int> _countMaintenance() async {
    final page = await MaintenanceRepository(widget.repository.api).list(
      const ListQuery(
        page: 0,
        size: 1,
        sort: 'maintenanceDate,desc',
        search: '',
        filters: {},
      ),
      vehicle: _id,
    );
    return page.total;
  }

  Future<int> _countExpired() async {
    final repo = DocumentRepository(widget.repository.api);
    var expired = 0;
    var index = 0;
    while (true) {
      final page = await repo.list(
        ListQuery(
          page: index,
          size: 50,
          sort: 'expiryDate,asc',
          search: '',
          filters: const {},
        ),
        vehicle: _id,
      );
      for (final row in page.items) {
        if (documentExpiryStatus(row) != 'EXPIRED') return expired;
        expired++;
      }
      if (++index >= page.pages || !mounted) return expired;
    }
  }

  int get _id => _vehicle.number('id');

  Future<void> _refresh() async {
    final latest = await widget.repository.get(_id);
    if (mounted) {
      setState(() => _vehicle = latest);
      widget.onChanged();
    }
  }

  @override
  Widget build(BuildContext context) {
    final active = _vehicle.text('status') == 'ACTIVE';
    return RecordDetailsPanel(
      title: _vehicle.text('vehicleNumber'),
      subtitle: [
        readable(_vehicle.text('type')),
        [
          _vehicle.text('brand'),
          _vehicle.text('model'),
        ].where((value) => value.isNotEmpty).join(' '),
      ].where((value) => value.isNotEmpty).join(' · '),
      status: StatusBadge(_vehicle.text('status'), showDot: true),
      tabs: EditorPanelTabs(
        selected: _tab,
        onSelected: (tab) => setState(() => _tab = tab),
        labels: {
          for (final tab in _VehicleTab.values)
            tab: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(readable(tab.name)),
                if (tab == _VehicleTab.documents)
                  _tabCount(_expired, expired: true),
                if (tab == _VehicleTab.maintenance)
                  _tabCount(_maintenanceCount),
              ],
            ),
        },
      ),
      actions: [
        DetailAction('Delete', (context) async {
          if (!await confirmAction(
            context,
            'Delete ${_vehicle.text('vehicleNumber')}?',
            'Delete',
          )) {
            return;
          }
          await widget.repository.delete(_id);
          if (!context.mounted) return;
          showToast(context, 'Vehicle deleted.');
          widget.onChanged();
          Navigator.pop(context);
        }, destructive: true),
        DetailAction(active ? 'Deactivate' : 'Activate', (context) async {
          try {
            await widget.repository.save(_id, {
              for (final key in [
                'vehicleNumber',
                'brand',
                'company',
                'model',
                'type',
              ])
                key: _vehicle[key],
              'status': active ? 'INACTIVE' : 'ACTIVE',
            });
          } on ApiException catch (error) {
            const warning =
                'Please update the expired documents to activate this vehicle.';
            if (active ||
                error.status != 409 ||
                !error.message.contains(warning)) {
              rethrow;
            }
            if (!context.mounted) return;
            final openDocuments = await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Vehicle cannot be activated'),
                content: const Text(warning),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('View documents'),
                  ),
                ],
              ),
            );
            if (mounted && openDocuments == true) {
              setState(() => _tab = _VehicleTab.documents);
            }
            return;
          }
          if (context.mounted) {
            showToast(
              context,
              active ? 'Vehicle deactivated.' : 'Vehicle activated.',
            );
          }
          await _refresh();
        }),
        DetailAction('Update details', (context) async {
          if (await editVehicle(context, vehicle: _vehicle)) await _refresh();
        }, primary: true),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          switch (_tab) {
            _VehicleTab.details => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_vehicle['hasPhoto'] == true)
                  FleetPhoto(
                    key: ObjectKey(_vehicle),
                    load: () => widget.repository.photo(_id),
                  ),
                RecordDetails({
                  'ID': _id,
                  'Vehicle number': _vehicle.text('vehicleNumber'),
                  'Brand': _vehicle.text('brand'),
                  'Model': _vehicle.text('model'),
                  'Company': _vehicle.text('company'),
                  'Type': readable(_vehicle.text('type')),
                  'Status': StatusBadge(_vehicle.text('status')),
                }),
              ],
            ),
            _VehicleTab.documents => DocumentRecords(
              vehicleId: _id,
              onChanged: () => setState(() {
                _expired = _countExpired();
              }),
            ),
            _VehicleTab.maintenance => MaintenanceRecords(
              vehicleId: _id,
              onVehicleChanged: () {
                setState(() {
                  _maintenanceCount = _countMaintenance();
                });
                runAction(context, _refresh);
              },
            ),
            _VehicleTab.driver => AssignmentRecords(vehicleId: _id),
          },
        ],
      ),
    );
  }

  Widget _tabCount(Future<int>? future, {bool expired = false}) =>
      FutureBuilder<int>(
        future: future,
        builder: (context, snapshot) {
          final count = snapshot.data ?? 0;
          if (count == 0) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Text(
              expired ? '· $count expired' : '· $count',
              style: expired
                  ? TextStyle(color: Theme.of(context).colorScheme.error)
                  : null,
            ),
          );
        },
      );
}
