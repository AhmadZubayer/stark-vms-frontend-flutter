import 'package:flutter/material.dart';

import '../../core/models/api_model.dart';

class InlineRecordPicker extends StatefulWidget {
  const InlineRecordPicker({
    super.key,
    required this.fetch,
    required this.title,
    required this.hint,
    required this.label,
    required this.onSelected,
    this.enabled = true,
    this.selectedId,
    this.selectedNumber,
  });

  final Future<PagedResult> Function(String search) fetch;
  final String title;
  final String hint;
  final String Function(Json row) label;
  final ValueChanged<Json> onSelected;
  final bool enabled;
  final int? selectedId;
  final String? selectedNumber;

  @override
  State<InlineRecordPicker> createState() => _InlineRecordPickerState();
}

class _InlineRecordPickerState extends State<InlineRecordPicker> {
  Future<PagedResult>? _results;

  void _search(String search) {
    final results = widget.fetch(search);
    setState(() {
      _results = results;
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
                    if (_results == null) {
                      _search('');
                    } else {
                      setState(() => _results = null);
                    }
                  },
            child: Row(
              children: [
                Expanded(child: Text(widget.selectedNumber ?? widget.title)),
                Icon(_results == null ? Icons.expand_more : Icons.expand_less),
              ],
            ),
          ),
          AnimatedSize(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 190),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: _results == null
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
                              decoration: InputDecoration(
                                hintText: widget.hint,
                                prefixIcon: const Icon(Icons.search, size: 16),
                                prefixIconConstraints: const BoxConstraints(
                                  minWidth: 30,
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 7,
                                ),
                                counterText: '',
                              ),
                              onChanged: _search,
                            ),
                            FutureBuilder<PagedResult>(
                              future: _results,
                              builder: (context, snapshot) {
                                if (snapshot.connectionState !=
                                    ConnectionState.done) {
                                  return const LinearProgressIndicator();
                                }
                                if (snapshot.hasError) {
                                  return const Text('Could not load options.');
                                }
                                final result = snapshot.requireData;
                                if (result.items.isEmpty) {
                                  return const Text('No matches found.');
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
                                          title: Text(widget.label(row)),
                                          selected:
                                              row.number('id') ==
                                              widget.selectedId,
                                          onTap: () {
                                            if (!widget.enabled) return;
                                            setState(() {
                                              _results = null;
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
