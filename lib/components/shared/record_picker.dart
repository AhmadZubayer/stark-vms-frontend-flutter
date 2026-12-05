import 'package:flutter/material.dart';
import '../../core/models/api_model.dart';
import 'editor_panel.dart';
import 'paged_list.dart';
import 'record_card.dart';

Future<Json?> pickRecord(
  BuildContext context, {
  required String title,
  required String hint,
  required FetchPage fetch,
  required String sort,
  required String Function(Json) name,
}) => showEditorPanel<Json>(
  context,
  (context) => EditorPanel(
    title: title,
    child: PagedList(
      fetch: fetch,
      searchHint: hint,
      sort: {sort: 'Name'},
      itemBuilder: (context, row, _) => RecordCard(
        title: name(row),
        onTap: () => Navigator.pop(context, row),
      ),
    ),
  ),
);
