import 'package:flutter/material.dart';

import '../../components/layout/fleet_page.dart';
import '../../components/shared/fleet_table.dart';
import '../../components/shared/paged_list.dart';
import '../../core/models/api_model.dart';
import '../../core/network/fleet_scope.dart';
import 'data/driver_repository.dart';
import 'widgets/driver_details_panel.dart';
import 'widgets/driver_editor.dart';

class DriversPage extends StatefulWidget {
  const DriversPage({super.key});

  @override
  State<DriversPage> createState() => _DriversPageState();
}

class _DriversPageState extends State<DriversPage> {
  final _list = GlobalKey<PagedListState>();

  @override
  Widget build(BuildContext context) {
    final repo = DriverRepository(FleetScope.of(context));
    return FleetPage(
      title: 'Drivers',
      actions: [
        FilledButton.icon(
          icon: const Icon(Icons.add, size: 17),
          label: const Text('Add driver'),
          onPressed: () async {
            if (await editDriver(context, repo) && mounted) {
              _list.currentState?.refresh(resetPage: true);
            }
          },
        ),
      ],
      child: PagedList(
        key: _list,
        fetch: repo.list,
        searchHint: 'Name, phone or license number',
        filters: [ListFilter('status', 'Status', driverStatuses)],
        sort: const {
          'fullName,asc': 'Name A–Z',
          'fullName,desc': 'Name Z–A',
          'licenseExpiryDate,asc': 'Earliest license expiry',
          'createdAt,desc': 'Newest first',
          'status,asc': 'Status',
        },
        empty: 'No drivers match this search.',
        resultsBuilder: (context, rows, refresh) => FleetTable(
          key: const ValueKey('drivers-table'),
          rows: rows,
          columns: [
            FleetColumn('ID', (row) => fleetCell(row['id']), numeric: true),
            FleetColumn('Name', (row) => fleetCell(row.text('fullName'))),
            FleetColumn('Phone no.', (row) => fleetCell(row.text('phone'))),
            FleetColumn(
              'Assigned car',
              (row) => fleetCell(
                row.text('currentVehicleNumber').isEmpty
                    ? 'Not assigned'
                    : row.text('currentVehicleNumber'),
              ),
            ),
          ],
          onOpen: (row) => showDriverDetails(context, repo, row, () {
            if (mounted) refresh();
          }),
        ),
      ),
    );
  }
}
