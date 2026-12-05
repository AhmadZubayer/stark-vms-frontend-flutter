typedef Json = Map<String, dynamic>;

extension JsonFields on Json {
  String text(String key) => this[key]?.toString() ?? '';
  int number(String key) => (this[key] as num).toInt();
  Json object(String key) => this[key] as Json;
}

class PagedResult {
  const PagedResult(this.items, this.page, this.size, this.total, this.pages);

  final List<Json> items;
  final int page;
  final int size;
  final int total;
  final int pages;

  factory PagedResult.fromJson(Json response) {
    final metadata = response['page'] is Json
        ? response.object('page')
        : response;
    return PagedResult(
      (response['content'] as List).cast<Json>(),
      metadata.number('number'),
      metadata.number('size'),
      metadata.number('totalElements'),
      metadata.number('totalPages'),
    );
  }
}

class ListQuery {
  const ListQuery({
    required this.page,
    required this.size,
    required this.sort,
    required this.search,
    required this.filters,
  });

  final int page;
  final int size;
  final String sort;
  final String search;
  final Map<String, String> filters;

  Map<String, String> get parameters => {
    'page': '$page',
    'size': '$size',
    if (sort.isNotEmpty) 'sort': sort,
    if (search.trim().isNotEmpty) 'q': search.trim(),
    ...filters,
  };
}
