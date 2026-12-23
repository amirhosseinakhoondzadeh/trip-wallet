import 'package:material_ui/material_ui.dart';

/// Whether the screen should follow Apple's conventions rather than
/// Material's. Follows the theme's platform, so tests can switch it.
bool isCupertino(BuildContext context) {
  final platform = Theme.of(context).platform;
  return platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;
}

/// Apple's system red, for destructive actions on iOS.
Color cupertinoRed(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const Color(0xFFFF453A)
    : const Color(0xFFFF3B30);
