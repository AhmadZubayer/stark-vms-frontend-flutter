import 'package:flutter/material.dart';

import '../../components/layout/fleet_page.dart';
import '../../components/shared/record_card.dart';
import 'widgets/maintenance_records.dart';

class MaintenancePage extends StatefulWidget {
  const MaintenancePage({super.key, this.status});

  final String? status;

  @override
  State<MaintenancePage> createState() => _MaintenancePageState();
}

class _MaintenancePageState extends State<MaintenancePage> {
  final _records = GlobalKey<MaintenanceRecordsState>();

  @override
  Widget build(BuildContext context) => FleetPage(
    title: 'Maintenance',
    actions: [
      FilledButton.icon(
        onPressed: () => runAction(context, () async {
          await _records.currentState?.createRecord();
        }),
        icon: const Icon(Icons.add, size: 18),
        label: const Text('Add maintenance'),
      ),
    ],
    child: MaintenanceRecords(key: _records, status: widget.status),
  );
}
