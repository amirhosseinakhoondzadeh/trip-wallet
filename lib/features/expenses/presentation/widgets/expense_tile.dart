import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/money/money_format.dart';
import '../../../../core/widgets/adaptive.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../domain/expense.dart';
import 'category_icon.dart';

/// One expense in a trip. Tap to edit, swipe towards the start to delete.
class ExpenseTile extends StatelessWidget {
  const ExpenseTile({
    super.key,
    required this.expense,
    required this.onTap,
    required this.onDelete,
  });

  final Expense expense;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  /// Where the text of a tile starts, for separators that line up with it.
  static double textIndent(BuildContext context) =>
      isCupertino(context) ? 16 + _CategoryIcon.cupertinoSize + 12 : 16;

  Future<bool> _confirmDelete(BuildContext context) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete expense?',
      message: '"${expense.title}" will be removed from this trip.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (confirmed) HapticFeedback.mediumImpact();
    return confirmed;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cupertino = isCupertino(context);
    final subtitle = expense.note.isEmpty
        ? expense.category.label
        : '${expense.category.label}, ${expense.note}';

    final amount = Text(
      MoneyFormat.format(expense.amount),
      style: theme.textTheme.titleMedium?.copyWith(
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
    final details = Text(
      subtitle,
      style: theme.textTheme.bodyMedium?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
    // Nothing is cut: the title and details wrap. At large text sizes the
    // amount moves under them, so the text keeps the row's full width.
    final stacked = isLargeText(context);
    final tile = ListTile(
      onTap: onTap,
      minVerticalPadding: cupertino ? 10 : 12,
      horizontalTitleGap: cupertino ? 12 : 16,
      leading: _CategoryIcon(expense: expense),
      title: Text(expense.title),
      subtitle: stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [details, const SizedBox(height: 4), amount],
            )
          : details,
      trailing: stacked ? null : amount,
    );

    return Dismissible(
      key: ValueKey('expense-${expense.id}'),
      direction: DismissDirection.endToStart,
      background: _DeleteBackground(cupertino: cupertino),
      confirmDismiss: (_) => _confirmDelete(context),
      onDismissed: (_) => onDelete(),
      // Swiping is not the only way: screen readers get a Delete action.
      child: Semantics(
        customSemanticsActions: {
          const CustomSemanticsAction(label: 'Delete'): () async {
            if (await _confirmDelete(context)) onDelete();
          },
        },
        child: tile,
      ),
    );
  }
}

class _CategoryIcon extends StatelessWidget {
  const _CategoryIcon({required this.expense});

  static const cupertinoSize = 30.0;

  final Expense expense;

  @override
  Widget build(BuildContext context) {
    final category = expense.category;
    if (isCupertino(context)) {
      // Like the icons in iOS Settings: a filled rounded square with a white
      // glyph, the same colour in light and dark.
      return Container(
        width: cupertinoSize,
        height: cupertinoSize,
        decoration: BoxDecoration(
          color: category.colorFor(Brightness.light),
          borderRadius: BorderRadius.circular(7),
        ),
        child: Icon(category.icon, color: Colors.white, size: 18),
      );
    }
    // Material: a tonal circle with the glyph in the category colour.
    final color = category.colorFor(Theme.of(context).brightness);
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        shape: BoxShape.circle,
      ),
      child: Icon(category.icon, color: color, size: 22),
    );
  }
}

class _DeleteBackground extends StatelessWidget {
  const _DeleteBackground({required this.cupertino});

  final bool cupertino;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (cupertino) {
      // The red swipe action of an iOS list row.
      return Container(
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsetsDirectional.only(end: 20),
        // The higher contrast system red, so the white label reads clearly.
        color: const Color(0xFFD70015),
        child: const Text(
          'Delete',
          style: TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }
    return Container(
      alignment: AlignmentDirectional.centerEnd,
      padding: const EdgeInsetsDirectional.only(end: 24),
      color: scheme.errorContainer,
      child: Icon(Icons.delete_outline, color: scheme.onErrorContainer),
    );
  }
}
