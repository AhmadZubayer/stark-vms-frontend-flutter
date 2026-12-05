import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../components/shared/record_card.dart';
import '../../core/models/api_model.dart';
import '../documents/data/document_repository.dart';

class NotificationsPanel extends StatefulWidget {
  const NotificationsPanel({super.key, required this.repository});

  final DocumentRepository repository;

  @override
  State<NotificationsPanel> createState() => _NotificationsPanelState();
}

class _NotificationsPanelState extends State<NotificationsPanel> {
  static const _filters = {
    '': 'All',
    'EXPIRED': 'Expired',
    'EXPIRING_SOON': 'Expiring soon',
  };
  String _filter = '';
  int _page = 0;
  late Future<PagedResult> _alerts = _load();

  Future<PagedResult> _load() => widget.repository.list(
    ListQuery(
      page: _page,
      size: 10,
      sort: 'expiryDate,asc',
      search: '',
      filters: {if (_filter.isNotEmpty) 'expiry': _filter},
    ),
    alertsOnly: true,
  );

  void _select(String filter, int page) {
    setState(() {
      _filter = filter;
      _page = page;
      _alerts = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Notifications', style: theme.textTheme.titleLarge),
              ),
              IconButton(
                tooltip: 'Close notifications',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded, size: 18),
              ),
            ],
          ),
          Wrap(
            spacing: 4,
            children: [
              for (final filter in _filters.entries)
                if (_filter == filter.key)
                  FilledButton(
                    onPressed: () => _select(filter.key, 0),
                    child: Text(filter.value),
                  )
                else
                  TextButton(
                    onPressed: () => _select(filter.key, 0),
                    child: Text(filter.value),
                  ),
            ],
          ),
          const Divider(height: 12),
          Expanded(
            child: FutureBuilder<PagedResult>(
              future: _alerts,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: TextButton(
                      onPressed: () => _select(_filter, _page),
                      child: const Text('Could not load notifications. Retry'),
                    ),
                  );
                }
                final result = snapshot.requireData;
                if (result.items.isEmpty) {
                  return const Center(
                    child: Text('No document expiry alerts.'),
                  );
                }
                return Column(
                  children: [
                    Expanded(
                      child: ListView.separated(
                        padding: EdgeInsets.zero,
                        itemCount: result.items.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final row = result.items[index];
                          final document = row['document'] is Json
                              ? row.object('document')
                              : row;
                          final status = row.text('expiryStatus');
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 4,
                            ),
                            leading: const Icon(
                              Icons.event_busy_outlined,
                              size: 19,
                            ),
                            title: Text(
                              readable(document.text('type')),
                              style: theme.textTheme.titleSmall,
                            ),
                            subtitle: Text(
                              [
                                row.text('vehicleNumber'),
                                document.text('expiryDate'),
                              ].where((value) => value.isNotEmpty).join(' / '),
                            ),
                            trailing: StatusBadge(status),
                            onTap: () {
                              final router = GoRouter.of(context);
                              Navigator.pop(context);
                              router.go(
                                Uri(
                                  path: '/documents',
                                  queryParameters: {
                                    if (status.isNotEmpty) 'expiry': status,
                                  },
                                ).toString(),
                              );
                            },
                          );
                        },
                      ),
                    ),
                    if (result.pages > 1)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text('${_page + 1} / ${result.pages}'),
                          IconButton(
                            tooltip: 'Previous alerts',
                            onPressed: _page > 0
                                ? () => _select(_filter, _page - 1)
                                : null,
                            icon: const Icon(Icons.chevron_left_rounded),
                          ),
                          IconButton(
                            tooltip: 'Next alerts',
                            onPressed: _page + 1 < result.pages
                                ? () => _select(_filter, _page + 1)
                                : null,
                            icon: const Icon(Icons.chevron_right_rounded),
                          ),
                        ],
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
