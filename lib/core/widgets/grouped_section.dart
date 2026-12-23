import 'package:material_ui/material_ui.dart';

import 'adaptive.dart';

/// A titled group of rows, drawn the way each platform draws grouped lists.
///
/// iOS: one inset rounded group with hairline separators, like Settings.
/// Android: Material 3 segmented list items, a large radius on the outside
/// of the group and a small one between items, with a small gap.
class GroupedSection extends StatelessWidget {
  const GroupedSection({
    super.key,
    this.header,
    this.headerTrailing,
    required this.children,
    this.separatorIndent = 16,
  });

  final String? header;

  /// Short text at the end of the header line, for example "Day 3".
  final String? headerTrailing;
  final List<Widget> children;

  /// Where the iOS separator starts, so it lines up with the row's text.
  final double separatorIndent;

  /// The corner radius of a group, also used by other cards on the screen
  /// so they sit together.
  static double radiusOf(BuildContext context) =>
      isCupertino(context) ? 12 : 20;

  @override
  Widget build(BuildContext context) {
    final cupertino = isCupertino(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (header != null)
          _SectionHeader(title: header!, trailing: headerTrailing),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: cupertino ? _insetGroup(context) : _segmented(context),
        ),
      ],
    );
  }

  Widget _insetGroup(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Theme(
      // iOS rows highlight in grey while pressed and do not ripple.
      data: theme.copyWith(
        splashFactory: NoSplash.splashFactory,
        highlightColor: scheme.onSurface.withValues(alpha: 0.08),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radiusOf(context)),
        child: Material(
          color: scheme.surfaceContainerLow,
          child: Column(
            children: [
              for (final (i, child) in children.indexed) ...[
                if (i > 0)
                  Divider(height: 0.5, thickness: 0.5, indent: separatorIndent),
                child,
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _segmented(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final outer = Radius.circular(radiusOf(context));
    const inner = Radius.circular(4);
    final last = children.length - 1;
    return Column(
      children: [
        for (final (i, child) in children.indexed)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 2),
            child: ClipRRect(
              borderRadius: BorderRadius.vertical(
                top: i == 0 ? outer : inner,
                bottom: i == last ? outer : inner,
              ),
              child: Material(color: scheme.surfaceContainerLow, child: child),
            ),
          ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.trailing});

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cupertino = isCupertino(context);
    // iOS: quiet secondary text above the group. Android: the Material list
    // subheader, small and in the primary colour.
    final style = cupertino
        ? theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          )
        : theme.textTheme.titleSmall?.copyWith(
            color: theme.colorScheme.primary,
          );
    final trailingStyle = cupertino
        ? style
        : theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          );
    return Padding(
      padding: EdgeInsets.fromLTRB(32, 24, 32, cupertino ? 6 : 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(
            child: Semantics(header: true, child: Text(title, style: style)),
          ),
          if (trailing != null) Text(trailing!, style: trailingStyle),
        ],
      ),
    );
  }
}
