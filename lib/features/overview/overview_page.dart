import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../components/layout/fleet_page.dart';
import '../../components/shared/paged_list.dart';
import '../../components/shared/record_card.dart';
import '../../core/models/api_model.dart';
import '../../core/network/fleet_scope.dart';
import '../../theme/app_theme.dart';
import '../documents/data/document_repository.dart';

class OverviewPage extends StatefulWidget {
  const OverviewPage({super.key});

  @override
  State<OverviewPage> createState() => _OverviewPageState();
}

class _OverviewPageState extends State<OverviewPage> {
  Future<Json>? _data;
  Future<Json?>? _health;
  Future<PagedResult>? _alerts;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_data == null) _load();
  }

  void _load() {
    final api = FleetScope.of(context);
    _data = api.get('/api/dashboard');
    _health = api
        .request('GET', '/api/health', authenticated: false)
        .then((data) => data is Json ? data : null);
    _alerts = DocumentRepository(api).list(
      const ListQuery(
        page: 0,
        size: 3,
        sort: 'expiryDate,asc',
        search: '',
        filters: {},
      ),
      alertsOnly: true,
    );
    // The overview may resolve after the alerts request.
    _alerts!.ignore();
  }

  void _refresh() => setState(_load);

  @override
  Widget build(BuildContext context) => FleetPage(
    title: 'Overview',
    actions: [
      OutlinedButton.icon(
        onPressed: _refresh,
        icon: const Icon(Icons.refresh_rounded, size: 17),
        label: const Text('Refresh'),
      ),
    ],
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Fleet summary', style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 12),
        FutureBuilder<Json>(
          future: _data,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const LinearProgressIndicator();
            }
            if (snapshot.hasError) {
              return LoadFailure(snapshot.error!, _refresh);
            }
            return _summary(context, snapshot.requireData);
          },
        ),
        const SizedBox(height: 12),
        _OverviewCard(
          title: 'System health',
          child: FutureBuilder<Json?>(
            future: _health,
            builder: (context, snapshot) {
              final checking = snapshot.connectionState != ConnectionState.done;
              final health = snapshot.data;
              final connected = health?.text('status') == 'UP';
              final database = health?['databaseConnected'];
              final green = Theme.of(context).brightness == Brightness.dark
                  ? Color.lerp(AppColors.green, AppColors.white, .45)!
                  : AppColors.green;
              Widget line(String label, String value, bool good) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('$label: '),
                  Text(
                    value,
                    style: TextStyle(
                      color: good ? green : null,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              );
              return Wrap(
                spacing: 28,
                runSpacing: 8,
                children: [
                  line(
                    'Backend',
                    checking
                        ? 'Checking…'
                        : connected
                        ? 'Connected'
                        : 'Unavailable',
                    !checking && connected,
                  ),
                  line(
                    'Database',
                    checking
                        ? 'Checking…'
                        : switch (database) {
                            true => 'Connected',
                            false => 'Disconnected',
                            _ => 'Unknown',
                          },
                    !checking && database == true,
                  ),
                ],
              );
            },
          ),
        ),
      ],
    ),
  );

  Widget _summary(BuildContext context, Json summary) {
    final vehicles = summary.object('vehicles');
    final counts = vehicles.object('byStatus');
    final documents = summary.object('documents');
    final total = _count(vehicles, 'total');
    final active = _count(counts, 'ACTIVE');
    final service = _count(counts, 'MAINTENANCE');
    final inactive = _count(counts, 'INACTIVE');
    final expired = _count(documents, 'expired');
    final soon = _count(documents, 'expiringSoon');
    final current = (_count(documents, 'total') - expired - soon).clamp(
      0,
      _count(documents, 'total'),
    );
    String share(int count) =>
        '${total == 0 ? 0 : (count * 100 / total).round()}% of fleet';
    final fleet = [
      (label: 'Active', count: active, color: AppColors.green),
      (label: 'Maintenance', count: service, color: AppColors.corporateBlue),
      (
        label: 'Inactive',
        count: inactive,
        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: .32),
      ),
    ];
    final expiry = [
      (label: 'Expired', count: expired, color: AppColors.red),
      (
        label: 'Expiring in ${documents.text('warningDays')} days',
        count: soon,
        color: AppColors.corporateBlue,
      ),
      (label: 'Other', count: current, color: AppColors.green),
    ];

    return Column(
      children: [
        _CardGrid(
          columns: 4,
          children: [
            _metric(
              context,
              'Total vehicles',
              total,
              'Across the whole fleet',
              Icons.directions_car_outlined,
              '/vehicles',
            ),
            _metric(
              context,
              'Active',
              active,
              share(active),
              Icons.check_circle_outline,
              '/vehicles?status=ACTIVE',
            ),
            _metric(
              context,
              'Under maintenance',
              service,
              share(service),
              Icons.build_outlined,
              '/vehicles?status=MAINTENANCE',
            ),
            _metric(
              context,
              'Documents need action',
              expired + soon,
              '$expired expired · $soon expiring',
              Icons.event_outlined,
              '/documents',
            ),
          ],
        ),
        const SizedBox(height: 12),
        _CardGrid(
          columns: 2,
          children: [
            _OverviewCard(
              title: 'Fleet status',
              child: Wrap(
                spacing: 20,
                runSpacing: 14,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _FleetRing(total: total, segments: fleet),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final segment in fleet)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: _legend(segment),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            _OverviewCard(
              title: 'Document expiry',
              action: TextButton(
                onPressed: () => context.go('/documents'),
                child: const Text('View all'),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox(
                      height: 8,
                      child: Row(
                        children: [
                          if (expiry.every((segment) => segment.count == 0))
                            Expanded(
                              child: ColoredBox(
                                color: Theme.of(
                                  context,
                                ).colorScheme.outlineVariant,
                              ),
                            ),
                          for (final segment in expiry)
                            if (segment.count > 0)
                              Expanded(
                                flex: segment.count,
                                child: ColoredBox(color: segment.color),
                              ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    children: [for (final segment in expiry) _legend(segment)],
                  ),
                  FutureBuilder<PagedResult>(
                    future: _alerts,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState != ConnectionState.done) {
                        return const SizedBox.shrink();
                      }
                      final rows = snapshot.data?.items ?? [];
                      if (snapshot.hasError) {
                        return const Padding(
                          padding: EdgeInsets.only(top: 10),
                          child: Text('Could not load document alerts.'),
                        );
                      }
                      if (rows.isEmpty) {
                        return const Padding(
                          padding: EdgeInsets.only(top: 10),
                          child: Text('No expiry alerts.'),
                        );
                      }
                      return Column(
                        children: [
                          for (final row in rows) ...[
                            const Divider(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _alertTitle(row),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                StatusBadge(row.text('expiryStatus')),
                              ],
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _maintenance(context, summary.object('maintenance')),
      ],
    );
  }

  String _alertTitle(Json row) {
    final document = row['document'] is Json ? row.object('document') : row;
    return [
      row.text('vehicleNumber'),
      readable(document.text('type')),
    ].where((value) => value.isNotEmpty).join(' · ');
  }

  Widget _maintenance(BuildContext context, Json data) {
    final counts = data.object('byStatus');
    return _OverviewCard(
      title: 'Maintenance',
      action: TextButton(
        onPressed: () => context.go('/maintenance'),
        child: const Text('View all'),
      ),
      child: Wrap(
        spacing: 24,
        runSpacing: 6,
        children: [
          Text('Total records: ${_count(data, 'total')}'),
          for (final key in [
            'SCHEDULED',
            'IN_PROGRESS',
            'COMPLETED',
            'CANCELLED',
          ])
            Text('${readable(key)}: ${_count(counts, key)}'),
          Text(
            'Completed service cost: ${(data['completedCost'] as num? ?? 0).toStringAsFixed(2)}',
          ),
        ],
      ),
    );
  }

  Widget _metric(
    BuildContext context,
    String label,
    int value,
    String note,
    IconData icon,
    String route,
  ) => _OverviewCard(
    title: label,
    icon: icon,
    onTap: () => context.go(route),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$value', style: Theme.of(context).textTheme.headlineLarge),
        Text(note, style: Theme.of(context).textTheme.bodySmall),
      ],
    ),
  );

  Widget _legend(_Segment segment) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      DecoratedBox(
        decoration: BoxDecoration(color: segment.color, shape: BoxShape.circle),
        child: const SizedBox.square(dimension: 8),
      ),
      const SizedBox(width: 6),
      Flexible(child: Text('${segment.label} ${segment.count}')),
    ],
  );
}

typedef _Segment = ({String label, int count, Color color});

int _count(Json data, String key) => (data[key] as num?)?.toInt() ?? 0;

class _FleetRing extends StatelessWidget {
  const _FleetRing({required this.total, required this.segments});
  final int total;
  final List<_Segment> segments;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sum = segments.fold(0, (sum, segment) => sum + segment.count);
    final colors = <Color>[];
    final stops = <double>[];
    var position = 0;
    for (final segment in segments.where((segment) => segment.count > 0)) {
      colors.addAll([segment.color, segment.color]);
      stops.add(position / sum);
      position += segment.count;
      stops.add(position / sum);
    }
    return SizedBox.square(
      dimension: 112,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: theme.colorScheme.outlineVariant,
          gradient: colors.isEmpty
              ? null
              : SweepGradient(colors: colors, stops: stops),
        ),
        child: Center(
          child: Container(
            width: 85,
            height: 85,
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              shape: BoxShape.circle,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('$total', style: theme.textTheme.titleLarge),
                Text('Vehicles', style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CardGrid extends StatelessWidget {
  const _CardGrid({required this.columns, required this.children});
  final int columns;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final count = constraints.maxWidth >= 850
          ? columns
          : constraints.maxWidth >= 460 && columns == 4
          ? 2
          : 1;
      final width = (constraints.maxWidth - (count - 1) * 12) / count;
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final child in children) SizedBox(width: width, child: child),
        ],
      );
    },
  );
}

class _OverviewCard extends StatelessWidget {
  const _OverviewCard({
    required this.title,
    required this.child,
    this.action,
    this.icon,
    this.onTap,
  });
  final String title;
  final Widget child;
  final Widget? action;
  final IconData? icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: BorderSide(
        color: theme.colorScheme.onSurface.withValues(alpha: .09),
      ),
    );
    return Material(
      color: theme.colorScheme.surface,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 17, color: theme.colorScheme.onSurface),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Text(title, style: theme.textTheme.titleSmall),
                  ),
                  ?action,
                ],
              ),
              const SizedBox(height: 8),
              child,
            ],
          ),
        ),
      ),
    );
  }
}
