import 'package:material_ui/material_ui.dart';

/// The contrast ratio between two opaque colours, as WCAG defines it.
double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final (light, dark) = la > lb ? (la, lb) : (lb, la);
  return (light + 0.05) / (dark + 0.05);
}

/// [color], darkened on a light [background] or lightened on a dark one
/// until text in it reaches [ratio]. The default leaves room above the 4.5:1
/// that normal text needs, since anti-aliased edges measure a little lower.
Color readableOn(Color background, Color color, {double ratio = 5.5}) {
  final towards = background.computeLuminance() > 0.18
      ? Colors.black
      : Colors.white;
  var result = color;
  for (var t = 0.05; contrastRatio(result, background) < ratio; t += 0.05) {
    if (t > 1) return towards;
    result = Color.lerp(color, towards, t)!;
  }
  return result;
}
