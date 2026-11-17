import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

/// Writes screenshots to the folder in SCREENSHOT_DIR, or build/screenshots.
Future<void> main() {
  final folder = Platform.environment['SCREENSHOT_DIR'] ?? 'build/screenshots';
  return integrationDriver(
    onScreenshot: (name, bytes, [args]) async {
      final file = File('$folder/$name.png');
      await file.create(recursive: true);
      await file.writeAsBytes(bytes);
      return true;
    },
  );
}
