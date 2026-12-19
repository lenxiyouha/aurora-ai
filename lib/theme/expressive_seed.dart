import 'package:material_ui/material_ui.dart';

/// The single source of color input for Aurora's seeded tonal palettes.
///
/// Material 3 derives every rendered color from a seed using the HCT color
/// space. Widgets must never read these values directly; they only feed
/// [ColorScheme.fromSeed]. All UI colors come from `Theme.of(context).colorScheme`.
abstract final class ExpressiveSeed {
  /// Aurora violet — vivid, optimistic, and slightly electric.
  static const Color aurora = Color.fromARGB(255, 101, 67, 255);
}
