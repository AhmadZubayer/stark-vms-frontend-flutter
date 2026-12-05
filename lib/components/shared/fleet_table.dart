import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/models/api_model.dart';

class FleetColumn {
  const FleetColumn(this.label, this.cell, {this.numeric = false});

  final String label;
  final Widget Function(Json) cell;
  final bool numeric;
}

class FleetTable extends StatelessWidget {
  const FleetTable({
    super.key,
    required this.columns,
    required this.rows,
    required this.onOpen,
    this.minimumWidth = 640,
  });

  final List<FleetColumn> columns;
  final List<Json> rows;
  final ValueChanged<Json> onOpen;
  final double minimumWidth;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final divider = scheme.onSurface.withValues(alpha: 0.10);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: divider),
          borderRadius: BorderRadius.circular(9),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(9),
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minWidth: math.max(minimumWidth, constraints.maxWidth),
                  ),
                  child: DataTable(
                    showCheckboxColumn: false,
                    horizontalMargin: 14,
                    columnSpacing: 20,
                    headingRowHeight: 36,
                    dataRowMinHeight: 42,
                    dataRowMaxHeight: 48,
                    headingRowColor: WidgetStatePropertyAll(
                      scheme.primary.withValues(alpha: 0.10),
                    ),
                    headingTextStyle: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    dataTextStyle: theme.textTheme.bodySmall,
                    dividerThickness: 0.65,
                    columns: [
                      for (final column in columns)
                        DataColumn(
                          label: Text(column.label),
                          numeric: column.numeric,
                        ),
                    ],
                    rows: [
                      for (final (index, row) in rows.indexed)
                        DataRow(
                          color: WidgetStateProperty.resolveWith((states) {
                            if (states.contains(WidgetState.hovered) ||
                                states.contains(WidgetState.focused)) {
                              return scheme.primary.withValues(alpha: 0.13);
                            }
                            return index.isEven
                                ? scheme.surface
                                : theme.scaffoldBackgroundColor;
                          }),
                          onSelectChanged: (_) => onOpen(row),
                          cells: [
                            for (final column in columns)
                              DataCell(column.cell(row)),
                          ],
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

Widget fleetCell(Object? value, {double maxWidth = 230}) {
  final text = value?.toString() ?? '';
  return ConstrainedBox(
    constraints: BoxConstraints(maxWidth: maxWidth),
    child: Text(
      text.isEmpty ? '—' : text,
      overflow: TextOverflow.ellipsis,
      maxLines: 1,
    ),
  );
}
