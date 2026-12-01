import 'package:flutter/material.dart';
import '../extensions/context_extensions.dart';
import 'adaptive_card.dart';

/// Column definition for [MagicDataTable].
@immutable
class MagicTableColumn<T> {
  const MagicTableColumn({
    required this.label,
    required this.cellBuilder,
    this.numeric = false,
  });

  final String label;
  final Widget Function(T row) cellBuilder;
  final bool numeric;
}

/// A responsive data table that renders a full table on tablet/desktop and
/// automatically switches to stacked cards on compact mobile viewports.
class MagicDataTable<T> extends StatelessWidget {
  /// Creates a [MagicDataTable].
  const MagicDataTable({
    super.key,
    required this.columns,
    required this.rows,
    this.onRowTap,
    this.lazyMobile = false,
  });

  /// Column definitions for the table.
  final List<MagicTableColumn<T>> columns;

  /// Row data items to display.
  final List<T> rows;

  /// Optional callback invoked when a row is tapped.
  final ValueChanged<T>? onRowTap;

  /// Whether compact mobile layouts use a lazy [ListView.separated] instead of
  /// an eager [Column].
  ///
  /// Set to `true` for large datasets when [MagicDataTable] is given bounded
  /// vertical height (for example as a `Scaffold.body` or inside `Expanded`).
  final bool lazyMobile;

  Widget _buildMobileCard(
    BuildContext context,
    T row,
    ThemeData theme,
    ColorScheme scheme,
  ) {
    return AdaptiveCard(
      onTap: onRowTap != null ? () => onRowTap!(row) : null,
      padding: const EdgeInsets.all(14),
      child: Column(
        children: <Widget>[
          for (var c = 0; c < columns.length; c++) ...<Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Flexible(
                  child: Text(
                    columns[c].label,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: columns[c].cellBuilder(row),
                  ),
                ),
              ],
            ),
            if (c < columns.length - 1) const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (context.isCompact) {
      if (lazyMobile) {
        return ListView.separated(
          itemCount: rows.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) =>
              _buildMobileCard(context, rows[index], theme, scheme),
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (var i = 0; i < rows.length; i++) ...<Widget>[
            _buildMobileCard(context, rows[i], theme, scheme),
            if (i < rows.length - 1) const SizedBox(height: 10),
          ],
        ],
      );
    }

    final tokens = context.magicTokens;

    return AdaptiveCard(
      padding: EdgeInsets.zero,
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: constraints.maxWidth),
            child: DataTable(
              showCheckboxColumn: false,
              headingRowHeight: 42,
              dataRowMinHeight: 48,
              dataRowMaxHeight: 56,
              dividerThickness: tokens.borderWidth,
              headingRowColor: WidgetStatePropertyAll<Color>(
                scheme.surfaceContainerHighest.withValues(alpha: 0.55),
              ),
              dataRowColor: WidgetStateProperty.resolveWith<Color?>((states) {
                if (states.contains(WidgetState.hovered)) {
                  return scheme.surfaceContainerLow;
                }
                return null;
              }),
              columns: <DataColumn>[
                for (final col in columns)
                  DataColumn(
                    numeric: col.numeric,
                    label: Text(
                      col.label,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
              ],
              rows: <DataRow>[
                for (final row in rows)
                  DataRow(
                    onSelectChanged:
                        onRowTap != null ? (_) => onRowTap!(row) : null,
                    cells: <DataCell>[
                      for (final col in columns) DataCell(col.cellBuilder(row)),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
