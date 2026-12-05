import 'package:flutter/material.dart';

import '../../../components/shared/editor_panel.dart';
import '../../../components/shared/document_viewer.dart';
import '../../../components/shared/record_card.dart';
import '../../../components/shared/record_details_panel.dart';
import '../../../core/models/api_model.dart';
import '../data/driver_repository.dart';
import 'assignment_records.dart';
import 'driver_editor.dart';
import 'driver_files.dart';

Future<void> showDriverDetails(
  BuildContext context,
  DriverRepository repository,
  Json row,
  VoidCallback onChanged,
) => showEditorPanel<void>(
  context,
  (_) => _DriverDetails(repository, row, onChanged),
);

enum _DriverTab { details, assignments, files }

class _DriverDetails extends StatefulWidget {
  const _DriverDetails(this.repository, this.initial, this.onChanged);
  final DriverRepository repository;
  final Json initial;
  final VoidCallback onChanged;

  @override
  State<_DriverDetails> createState() => _DriverDetailsState();
}

class _DriverDetailsState extends State<_DriverDetails> {
  late Json _driver = widget.initial;
  var _tab = _DriverTab.details;
  var _assignmentRevision = 0;

  int get _id => _driver.number('id');

  Future<void> _refresh() async {
    final latest = await widget.repository.get(_id);
    if (mounted) {
      setState(() {
        _driver = latest;
        _assignmentRevision++;
      });
      widget.onChanged();
    }
  }

  @override
  Widget build(BuildContext context) {
    final active = _driver.text('status') == 'ACTIVE';
    final assigned = _driver.text('currentVehicleNumber');
    return RecordDetailsPanel(
      title: _driver.text('fullName'),
      subtitle: [
        _driver.text('phone'),
        if (assigned.isNotEmpty) assigned,
      ].where((value) => value.isNotEmpty).join(' · '),
      status: StatusBadge(_driver.text('status'), showDot: true),
      tabs: EditorPanelTabs(
        selected: _tab,
        onSelected: (tab) => setState(() => _tab = tab),
        labels: {
          for (final tab in _DriverTab.values) tab: Text(readable(tab.name)),
        },
      ),
      actions: [
        DetailAction('Delete', (context) async {
          if (!await confirmAction(
            context,
            'Delete ${_driver.text('fullName')}?',
            'Delete',
          )) {
            return;
          }
          await widget.repository.delete(_id);
          if (!context.mounted) return;
          showToast(context, 'Driver deleted.');
          widget.onChanged();
          Navigator.pop(context);
        }, destructive: true),
        DetailAction(active ? 'Deactivate' : 'Activate', (context) async {
          await widget.repository.setStatus(
            _id,
            active ? 'INACTIVE' : 'ACTIVE',
          );
          if (context.mounted) {
            showToast(
              context,
              active ? 'Driver deactivated.' : 'Driver activated.',
            );
          }
          await _refresh();
        }),
        if (active)
          DetailAction('Assign to vehicle', (context) async {
            if (await assignDriver(context, driverId: _id)) await _refresh();
          }),
        DetailAction('Update details', (context) async {
          if (await editDriver(context, widget.repository, existing: _driver)) {
            await _refresh();
          }
        }, primary: true),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          switch (_tab) {
            _DriverTab.details => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_driver.text('photoPath').isNotEmpty)
                  FleetPhoto(
                    key: ObjectKey(_driver),
                    load: () => widget.repository.download(_id, 'PHOTO'),
                  ),
                RecordDetails({
                  'ID': _id,
                  'Phone': _driver.text('phone'),
                  'Email': _driver.text('email'),
                  'Assigned car': assigned.isEmpty ? 'Not assigned' : assigned,
                  'License number': _driver.text('licenseNumber'),
                  'License type': readable(_driver.text('licenseType')),
                  'License expiry': _driver.text('licenseExpiryDate'),
                  'License validity': readable(
                    _driver.text('licenseExpiryStatus'),
                  ),
                  'National ID number': _driver.text('nidNumber'),
                  'Date of birth': _driver.text('dateOfBirth'),
                  'Address': _driver.text('address'),
                  'Status': StatusBadge(_driver.text('status')),
                }),
              ],
            ),
            _DriverTab.assignments => AssignmentRecords(
              key: ValueKey(_assignmentRevision),
              driverId: _id,
            ),
            _DriverTab.files => DriverFiles(
              repository: widget.repository,
              driver: _id,
              onChanged: () => runAction(context, _refresh),
            ),
          },
        ],
      ),
    );
  }
}
