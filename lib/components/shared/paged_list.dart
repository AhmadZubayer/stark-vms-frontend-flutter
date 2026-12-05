import 'dart:async';

import 'package:flutter/material.dart';

import 'fleet_menu.dart';

import '../../core/models/api_model.dart';

typedef FetchPage = Future<PagedResult> Function(ListQuery query);
typedef RecordsBuilder =
    Widget Function(
      BuildContext context,
      List<Json> rows,
      VoidCallback refresh,
    );
typedef RecordBuilder =
    Widget Function(BuildContext context, Json row, VoidCallback refresh);

class ListFilter {
  const ListFilter(this.key, this.label, this.options);
  final String key;
  final String label;
  final Map<String, String> options;
}

class PagedList extends StatefulWidget {
  const PagedList({
    super.key,
    required this.fetch,
    this.itemBuilder,
    this.resultsBuilder,
    required this.sort,
    this.searchHint,
    this.filters = const [],
    this.initialFilters = const {},
    this.empty = 'No matching records.',
    this.defaultSort,
    this.sortControl,
  });

  final FetchPage fetch;
  final RecordBuilder? itemBuilder;
  final RecordsBuilder? resultsBuilder;
  final Map<String, String> sort;
  final String? defaultSort;
  final Widget Function(String value, ValueChanged<String> onChanged)?
  sortControl;
  final String? searchHint;
  final List<ListFilter> filters;
  final Map<String, String> initialFilters;
  final String empty;

  @override
  State<PagedList> createState() => PagedListState();
}

class PagedListState extends State<PagedList> {
  late final Map<String, String> _filters = Map.of(widget.initialFilters);
  late String _sort = widget.defaultSort ?? widget.sort.keys.first;
  var _page = 0;
  var _size = 10;
  var _search = '';
  var _generation = 0;
  Timer? _timer;
  late Future<PagedResult> _result;

  @override
  void initState() {
    super.initState();
    _result = _load();
  }

  Future<PagedResult> _load() async {
    final generation = ++_generation;
    final query = ListQuery(
      page: _page,
      size: _size,
      sort: _sort,
      search: _search,
      filters: Map.of(_filters),
    );
    final result = await widget.fetch(query);
    if (query.page > 0 && result.items.isEmpty && result.pages <= query.page) {
      final previous = result.pages > 0 ? result.pages - 1 : 0;
      final fallback = await widget.fetch(
        ListQuery(
          page: previous,
          size: query.size,
          sort: query.sort,
          search: query.search,
          filters: query.filters,
        ),
      );
      if (mounted && generation == _generation) {
        _page = previous;
      }
      return fallback;
    }
    return result;
  }

  void refresh({bool resetPage = false}) {
    if (resetPage) _page = 0;
    setState(() {
      _result = _load();
    });
  }

  void _changeSort(String value) {
    _sort = value;
    refresh(resetPage: true);
  }

  void _searchChanged(String value) {
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 280), () {
      _search = value;
      refresh(resetPage: true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (widget.searchHint != null)
            SizedBox(
              width: 264,
              child: TextField(
                maxLength: 64,
                style: Theme.of(context).textTheme.bodyMedium,
                decoration: InputDecoration(
                  hintText: widget.searchHint,
                  hintStyle: Theme.of(context).textTheme.bodyMedium,
                  prefixIcon: const Icon(Icons.search, size: 18),
                  counterText: '',
                  isDense: true,
                ),
                onChanged: _searchChanged,
              ),
            ),
          for (final filter in widget.filters)
            _select(
              filter.label,
              _filters[filter.key] ?? '',
              {'': 'All', ...filter.options},
              (value) {
                if (value.isEmpty) {
                  _filters.remove(filter.key);
                } else {
                  _filters[filter.key] = value;
                }
                refresh(resetPage: true);
              },
            ),
          if (widget.sortControl case final buildSort?)
            buildSort(_sort, _changeSort)
          else ...[
            _select('Sort', _sort, widget.sort, _changeSort),
            IconButton(
              tooltip: 'Refresh list',
              onPressed: refresh,
              icon: const Icon(Icons.refresh, size: 19),
            ),
          ],
        ],
      ),
      const SizedBox(height: 10),
      FutureBuilder<PagedResult>(
        future: _result,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: LinearProgressIndicator(),
            );
          }
          if (snapshot.hasError) {
            return LoadFailure(snapshot.error!, refresh);
          }
          final result = snapshot.requireData;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (result.items.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(widget.empty),
                ),
              if (result.items.isNotEmpty)
                if (widget.resultsBuilder case final buildRows?)
                  buildRows(context, result.items, refresh)
                else
                  for (final row in result.items)
                    widget.itemBuilder!(context, row, refresh),
              if (result.total > 0)
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '${result.page * result.size + 1}–${result.page * result.size + result.items.length} of ${result.total}',
                    ),
                    IconButton(
                      tooltip: 'Previous page',
                      icon: const Icon(Icons.chevron_left),
                      onPressed: result.page == 0
                          ? null
                          : () {
                              _page = result.page - 1;
                              refresh();
                            },
                    ),
                    IconButton(
                      tooltip: 'Next page',
                      icon: const Icon(Icons.chevron_right),
                      onPressed: result.page + 1 >= result.pages
                          ? null
                          : () {
                              _page = result.page + 1;
                              refresh();
                            },
                    ),
                    _select(
                      'Rows',
                      '$_size',
                      const {'10': '10', '20': '20', '50': '50'},
                      (value) {
                        _size = int.parse(value);
                        refresh(resetPage: true);
                      },
                      width: 102,
                    ),
                  ],
                ),
            ],
          );
        },
      ),
    ],
  );

  Widget _select(
    String label,
    String value,
    Map<String, String> options,
    ValueChanged<String> change, {
    double? width,
  }) => SizedBox(
    width: width ?? (MediaQuery.sizeOf(context).width < 560 ? 136 : 198),
    child: FleetSelect(
      label: label,
      value: value,
      options: options,
      onChanged: change,
    ),
  );
}

class LoadFailure extends StatelessWidget {
  const LoadFailure(this.error, this.retry, {super.key});
  final Object error;
  final VoidCallback retry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Wrap(
      spacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          '$error',
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
        TextButton(onPressed: retry, child: const Text('Try again')),
      ],
    ),
  );
}
