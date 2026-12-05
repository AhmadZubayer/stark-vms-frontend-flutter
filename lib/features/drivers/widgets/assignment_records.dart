import 'package:flutter/material.dart';

import '../../../components/shared/editor_panel.dart';
import '../../../components/shared/fleet_menu.dart';
import '../../../theme/app_theme.dart';
import '../../../components/shared/paged_list.dart';
import '../../../components/shared/record_card.dart';
import '../../../components/shared/record_details_panel.dart';
import '../../../core/models/api_model.dart';
import '../../../core/network/fleet_scope.dart';
import '../data/driver_repository.dart';
import 'driver_editor.dart';

class AssignmentRecords extends StatefulWidget {
  const AssignmentRecords({super.key, this.vehicleId, this.driverId})
    : assert(vehicleId != null || driverId != null);
  final int? vehicleId;
  final int? driverId;
  @override
  State<AssignmentRecords> createState() => _AssignmentRecordsState();
}

class _AssignmentRecordsState extends State<AssignmentRecords> {
  final _history = GlobalKey<PagedListState>();
  Future<Json?>? _current;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.vehicleId != null) {
      _current ??= DriverRepository(
        FleetScope.of(context),
      ).currentAssignment(widget.vehicleId!);
    }
  }

  void _reload(DriverRepository repo) {
    if (!mounted) return;
    _history.currentState?.refresh(resetPage: true);
    setState(() {
      _current = repo.currentAssignment(widget.vehicleId!);
    });
  }

  @override
  Widget build(BuildContext context) {
    final repo = DriverRepository(FleetScope.of(context));
    final vehicle = widget.vehicleId;
    final theme = Theme.of(context);
    const historySort = {
      'assignedAt,desc': 'Newest first',
      'assignedAt,asc': 'Oldest first',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (vehicle != null) ...[
          FutureBuilder<Json?>(
            future: _current,
            builder: (context, result) {
              if (result.connectionState != ConnectionState.done) {
                return const LinearProgressIndicator();
              }
              if (result.hasError) {
                return LoadFailure(result.error!, () => _reload(repo));
              }
              final current = result.data;
              final name = current?.text('driverName') ?? '';
              final note = current?.text('note') ?? '';
              final assigned = current?.text('assignedAt') ?? '';
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _SectionLabel('Current driver'),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (current != null) ...[
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: AppColors.deepBlue,
                          foregroundColor: AppColors.white,
                          child: Text(
                            _initials(name),
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: AppColors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (current != null) ...[
                              Wrap(
                                spacing: 10,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    name,
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  const StatusBadge('ACTIVE', showDot: true),
                                ],
                              ),
                              const SizedBox(height: 3),
                              _SecondaryText(
                                _assignmentDates(
                                  context,
                                  assigned,
                                  '',
                                  current: true,
                                ),
                              ),
                              if (note.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                _SecondaryText(note),
                              ],
                            ] else
                              const Text('No driver is currently assigned.'),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 5,
                              children: [
                                FilledButton(
                                  onPressed: () => runAction(context, () async {
                                    if (await assignDriver(
                                      context,
                                      vehicleId: vehicle,
                                    )) {
                                      _reload(repo);
                                    }
                                  }),
                                  style: FilledButton.styleFrom(
                                    shape: const StadiumBorder(),
                                  ),
                                  child: Text(
                                    current == null
                                        ? 'Assign driver'
                                        : 'Change driver',
                                  ),
                                ),
                                if (current != null)
                                  TextButton(
                                    onPressed: () =>
                                        runAction(context, () async {
                                          if (await confirmAction(
                                            context,
                                            'Unassign $name?',
                                            'Unassign',
                                          )) {
                                            await repo.unassign(vehicle);
                                            if (context.mounted) {
                                              showToast(
                                                context,
                                                'Driver unassigned.',
                                              );
                                            }
                                            _reload(repo);
                                          }
                                        }),
                                    child: const Text('Unassign'),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          const Divider(),
          const SizedBox(height: 5),
        ],
        PagedList(
          key: _history,
          fetch: (query) => vehicle == null
              ? repo.driverHistory(widget.driverId!, query)
              : repo.vehicleHistory(vehicle, query),
          sort: historySort,
          sortControl: (value, change) => Row(
            children: [
              const Expanded(child: _SectionLabel('Assignment history')),
              FleetMenu<String>(
                label: 'Sort assignment history',
                options: historySort,
                selected: value,
                onSelected: change,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 8,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(historySort[value]!),
                      const Icon(Icons.expand_more_rounded, size: 16),
                    ],
                  ),
                ),
              ),
            ],
          ),
          empty: 'No assignment history.',
          resultsBuilder: (context, rows, _) => Column(
            children: [
              for (var i = 0; i < rows.length; i++)
                _AssignmentTimelineEntry(
                  row: rows[i],
                  title: rows[i].text(
                    vehicle == null ? 'vehicleNumber' : 'driverName',
                  ),
                  first: i == 0,
                  last: i == rows.length - 1,
                  onTap: () => _openAssignment(context, rows[i]),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

void _openAssignment(BuildContext context, Json row) => showEditorPanel<void>(
  context,
  (_) => EditorPanel(
    title: 'Assignment details',
    subtitle: [
      row.text('driverName'),
      row.text('vehicleNumber'),
    ].where((value) => value.isNotEmpty).join(' · '),
    status: StatusBadge(
      row['unassignedAt'] == null ? 'ACTIVE' : 'ENDED',
      showDot: true,
    ),
    child: RecordDetails({
      'Vehicle': row.text('vehicleNumber'),
      'Driver': row.text('driverName'),
      'Assigned': _date(row.text('assignedAt')),
      'Unassigned': _date(row.text('unassignedAt')),
      'Assigned by': row.text('assignedBy'),
      'Note': row.text('note'),
    }),
  ),
);

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => _SecondaryText(label.toUpperCase());
}

class _SecondaryText extends StatelessWidget {
  const _SecondaryText(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurface.withValues(alpha: .74),
      ),
    );
  }
}

class _AssignmentTimelineEntry extends StatelessWidget {
  const _AssignmentTimelineEntry({
    required this.row,
    required this.title,
    required this.first,
    required this.last,
    required this.onTap,
  });
  final Json row;
  final String title;
  final bool first;
  final bool last;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final active = row['unassignedAt'] == null;
    final neutral = theme.colorScheme.onSurface.withValues(alpha: .3);
    final activeDot = theme.brightness == Brightness.dark
        ? Color.lerp(AppColors.green, AppColors.white, .45)!
        : AppColors.green;
    return Stack(
      children: [
        if (!first || !last)
          Positioned(
            left: 4,
            top: first ? 14 : 0,
            bottom: last ? null : 0,
            height: last ? 14 : null,
            child: Container(width: 1, color: neutral),
          ),
        Positioned(
          left: 0,
          top: 13,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: active ? activeDot : theme.colorScheme.surface,
              border: Border.all(color: active ? activeDot : neutral),
            ),
            child: const SizedBox.square(dimension: 9),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 20),
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: theme.textTheme.titleSmall),
                        _SecondaryText(
                          _assignmentDates(
                            context,
                            row.text('assignedAt'),
                            row.text('unassignedAt'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (active)
                    const StatusBadge('ACTIVE')
                  else
                    const _SecondaryText('Ended'),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

String _initials(String name) => name
    .trim()
    .split(RegExp(r'\s+'))
    .where((part) => part.isNotEmpty)
    .take(2)
    .map((part) => part.characters.first.toUpperCase())
    .join();

String _assignmentDates(
  BuildContext context,
  String start,
  String end, {
  bool current = false,
}) {
  final assigned = DateTime.tryParse(start)?.toLocal();
  if (assigned == null) return '';
  final unassigned = DateTime.tryParse(end)?.toLocal();
  final localizations = MaterialLocalizations.of(context);
  String date(DateTime time) =>
      '${localizations.formatShortMonthDay(time)}, ${time.year}';
  final days = (unassigned ?? DateTime.now()).difference(assigned).inDays;
  final duration = days < 1
      ? 'under a day'
      : days == 1
      ? '1 day'
      : '$days days';
  final range = current
      ? 'Assigned ${date(assigned)}'
      : '${date(assigned)} → ${unassigned == null ? 'Present' : date(unassigned)}';
  return '$range · $duration';
}

String _date(String timestamp) =>
    timestamp.replaceFirst('T', ' ').split('.').first;
