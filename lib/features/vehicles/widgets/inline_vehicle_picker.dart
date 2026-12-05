import 'package:flutter/material.dart';

import '../../../components/shared/inline_record_picker.dart';
import '../../../core/models/api_model.dart';
import '../data/vehicle_repository.dart';

class InlineVehiclePicker extends StatelessWidget {
  const InlineVehiclePicker({
    super.key,
    required this.repository,
    required this.onSelected,
    this.enabled = true,
    this.selectedId,
    this.selectedNumber,
  });

  final VehicleRepository repository;
  final ValueChanged<Json> onSelected;
  final bool enabled;
  final int? selectedId;
  final String? selectedNumber;

  @override
  Widget build(BuildContext context) => InlineRecordPicker(
    title: 'Select a vehicle',
    hint: 'Search vehicle number',
    label: (row) => row.text('vehicleNumber'),
    fetch: (search) => repository.list(
      ListQuery(
        page: 0,
        size: 20,
        sort: 'vehicleNumber,asc',
        search: search,
        filters: const {},
      ),
    ),
    onSelected: onSelected,
    enabled: enabled,
    selectedId: selectedId,
    selectedNumber: selectedNumber,
  );
}
