import 'package:material_ui/material_ui.dart';

/// Whether the screen should follow Apple's conventions rather than
/// Material's. Follows the theme's platform, so tests can switch it.
bool isCupertino(BuildContext context) {
  final platform = Theme.of(context).platform;
  return platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;
}

/// Whether the user has chosen a large text size, about where iOS starts its
/// accessibility sizes. Layouts switch to stacking things vertically there.
bool isLargeText(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(10) >= 15;

/// Apple's system red in its higher contrast variant, for destructive text
/// on iOS. It reads at more than 4.5:1 on the grouped rows in both modes.
Color cupertinoRed(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const Color(0xFFFF6961)
    : const Color(0xFFD70015);
