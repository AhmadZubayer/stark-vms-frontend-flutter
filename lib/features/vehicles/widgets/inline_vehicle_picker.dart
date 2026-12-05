import 'package:flutter/material.dart';

import '../../../core/models/api_model.dart';
import '../data/vehicle_repository.dart';

class InlineVehiclePicker extends StatefulWidget {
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
  State<InlineVehiclePicker> createState() => _InlineVehiclePickerState();
}

class _InlineVehiclePickerState extends State<InlineVehiclePicker> {
  Future<PagedResult>? _vehicleResults;

  void _searchVehicles(String search) {
    final results = widget.repository.list(
      ListQuery(
        page: 0,
        size: 20,
        sort: 'vehicleNumber,asc',
        search: search,
        filters: const {},
      ),
    );
    setState(() {
      _vehicleResults = results;
    });
  }

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 300),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OutlinedButton(
            onPressed: !widget.enabled
                ? null
                : () {
                    if (_vehicleResults == null) {
                      _searchVehicles('');
                    } else {
                      setState(() => _vehicleResults = null);
                    }
                  },
            child: Row(
              children: [
                Expanded(
                  child: Text(widget.selectedNumber ?? 'Select a vehicle'),
                ),
                Icon(
                  _vehicleResults == null
                      ? Icons.expand_more
                      : Icons.expand_less,
                ),
              ],
            ),
          ),
          AnimatedSize(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 190),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: _vehicleResults == null
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Material(
                      color: Theme.of(context).colorScheme.surface,
                      clipBehavior: Clip.antiAlias,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: BorderSide(
                          color: Theme.of(
                            context,
                          ).colorScheme.onSurface.withValues(alpha: .18),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(7),
                        child: Column(
                          children: [
                            TextField(
                              autofocus: true,
                              maxLength: 64,
                              decoration: const InputDecoration(
                                hintText: 'Search vehicle number',
                                prefixIcon: Icon(Icons.search, size: 16),
                                prefixIconConstraints: BoxConstraints(
                                  minWidth: 30,
                                ),
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 7,
                                ),
                                counterText: '',
                              ),
                              onChanged: _searchVehicles,
                            ),
                            FutureBuilder<PagedResult>(
                              future: _vehicleResults,
                              builder: (context, snapshot) {
                                if (snapshot.connectionState !=
                                    ConnectionState.done) {
                                  return const LinearProgressIndicator();
                                }
                                if (snapshot.hasError) {
                                  return const Text('Could not load vehicles.');
                                }
                                final result = snapshot.requireData;
                                if (result.items.isEmpty) {
                                  return const Text('No vehicles found.');
                                }
                                return ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxHeight: 148,
                                  ),
                                  child: ListView(
                                    primary: false,
                                    shrinkWrap: true,
                                    padding: EdgeInsets.zero,
                                    children: [
                                      for (final row in result.items)
                                        ListTile(
                                          dense: true,
                                          visualDensity: VisualDensity.compact,
                                          minTileHeight: 32,
                                          title: Text(
                                            row.text('vehicleNumber'),
                                          ),
                                          selected:
                                              row.number('id') ==
                                              widget.selectedId,
                                          onTap: () {
                                            if (!widget.enabled) return;
                                            setState(() {
                                              _vehicleResults = null;
                                            });
                                            widget.onSelected(row);
                                          },
                                        ),
                                      if (result.pages > 1)
                                        const ListTile(
                                          title: Text(
                                            'Search to narrow the results.',
                                          ),
                                        ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    ),
  );
}
