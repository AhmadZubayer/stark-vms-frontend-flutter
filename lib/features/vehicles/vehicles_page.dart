import 'package:flutter/material.dart';

import '../../components/layout/fleet_page.dart';
import '../../components/shared/fleet_table.dart';
import '../../components/shared/paged_list.dart';
import '../../components/shared/record_card.dart';
import '../../core/models/api_model.dart';
import '../../core/network/fleet_scope.dart';
import 'data/vehicle_repository.dart';
import 'widgets/vehicle_editor.dart';
import 'widgets/vehicle_details_panel.dart';

class VehiclesPage extends StatefulWidget {
  const VehiclesPage({super.key, this.status});

  final String? status;

  @override
  State<VehiclesPage> createState() => _VehiclesPageState();
}

class _VehiclesPageState extends State<VehiclesPage> {
  final _list = GlobalKey<PagedListState>();

  @override
  Widget build(BuildContext context) {
    final repo = VehicleRepository(FleetScope.of(context));
    return FleetPage(
      title: 'Vehicles',
      actions: [
        FilledButton.icon(
          icon: const Icon(Icons.add, size: 17),
          label: const Text('Add vehicle'),
          onPressed: () async {
            if (await editVehicle(context) && mounted) {
              _list.currentState?.refresh(resetPage: true);
            }
          },
        ),
      ],
      child: PagedList(
        key: _list,
        fetch: repo.list,
        searchHint: 'Vehicle number, brand or model',
        filters: [ListFilter('status', 'Status', vehicleStatuses)],
        initialFilters: {
          if (vehicleStatuses.containsKey(widget.status))
            'status': widget.status!,
        },
        sort: const {
          'vehicleNumber,asc': 'Vehicle number A–Z',
          'vehicleNumber,desc': 'Vehicle number Z–A',
          'id,desc': 'Newest first',
          'status,asc': 'Status',
          'brand,asc': 'Brand',
        },
        empty: 'No vehicles match this search.',
        resultsBuilder: (context, rows, refresh) => FleetTable(
          key: const ValueKey('vehicles-table'),
          rows: rows,
          columns: [
            FleetColumn('ID', (row) => fleetCell(row['id']), numeric: true),
            FleetColumn(
              'Vehicle number',
              (row) => fleetCell(row.text('vehicleNumber')),
            ),
            FleetColumn(
              'Brand + model',
              (row) => fleetCell(
                [row.text('brand'), row.text('model')].join(' ').trim(),
              ),
            ),
            FleetColumn('Type', (row) => fleetCell(readable(row.text('type')))),
            FleetColumn('Status', (row) => StatusBadge(row.text('status'))),
          ],
          onOpen: (row) => showVehicleDetails(context, repo, row, () {
            if (mounted) refresh();
          }),
        ),
      ),
    );
  }
}
