import 'package:material_ui/material_ui.dart';

import 'expressive_color_schemes.dart';
import 'expressive_seed.dart';
import 'expressive_shapes.dart';
import 'expressive_typography.dart';

/// Assembles Aurora's light and dark Material 3 Expressive themes.
///
/// No widget reads colors from anywhere else: every component pulls its roles
/// from `Theme.of(context).colorScheme`. Shapes come from
/// [ExpressiveShapeTheme] and typography from the 30-role Expressive scale.
abstract final class ExpressiveTheme {
  static ThemeData light({ColorScheme? colorScheme}) {
    final ColorScheme scheme =
        colorScheme ?? ExpressiveColorSchemes.lightFromSeed(ExpressiveSeed.aurora);
    return _build(scheme, Brightness.light);
  }

  static ThemeData dark({ColorScheme? colorScheme}) {
    final ColorScheme scheme =
        colorScheme ?? ExpressiveColorSchemes.darkFromSeed(ExpressiveSeed.aurora);
    return _build(scheme, Brightness.dark);
  }

  static ThemeData _build(ColorScheme scheme, Brightness brightness) {
    final TextTheme textTheme = ExpressiveTypography.textTheme(scheme);
    const ExpressiveShapeTheme shapes = ExpressiveShapeTheme();

    OutlineInputBorder noIndicator({double radius = 32}) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(radius),
      borderSide: BorderSide.none,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      canvasColor: scheme.surface,
      primaryColor: scheme.primary,
      dividerColor: scheme.outlineVariant,
      splashFactory: NoSplash.splashFactory,
      splashColor: scheme.primary.withValues(alpha: 0.08),
      highlightColor: scheme.primary.withValues(alpha: 0.06),
      hoverColor: scheme.primary.withValues(alpha: 0.06),
      focusColor: scheme.primary.withValues(alpha: 0.14),
      visualDensity: VisualDensity.standard,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      iconTheme: IconThemeData(color: scheme.onSurface, size: 24),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),

      // Filled TextField, no active indicator, fully rounded shape.
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: scheme.surfaceContainerHighest,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
        border: noIndicator(radius: shapes.extraExtraLarge),
        enabledBorder: noIndicator(radius: shapes.extraExtraLarge),
        focusedBorder: noIndicator(radius: shapes.extraExtraLarge),
        disabledBorder: noIndicator(radius: shapes.extraExtraLarge),
        errorBorder: noIndicator(radius: shapes.extraExtraLarge),
        focusedErrorBorder: noIndicator(radius: shapes.extraExtraLarge),
        hintStyle: textTheme.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
        labelStyle: textTheme.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
        floatingLabelStyle: textTheme.labelMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        errorStyle: textTheme.bodySmall?.copyWith(color: scheme.error),
      ),

      textSelectionTheme: TextSelectionThemeData(
        cursorColor: scheme.primary,
        selectionColor: scheme.primary.withValues(alpha: 0.22),
        selectionHandleColor: scheme.primary,
      ),

      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        modalBackgroundColor: scheme.surfaceContainerLow,
        surfaceTintColor: scheme.surfaceTint,
        elevation: 0,
        modalElevation: 0,
        showDragHandle: false,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(shapes.sheetRadius),
          ),
        ),
      ),

      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onInverseSurface,
        ),
        actionTextColor: scheme.inversePrimary,
        elevation: 0,
        insetPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(shapes.large),
        ),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          disabledBackgroundColor: scheme.surfaceContainerHighest,
          disabledForegroundColor: scheme.onSurface.withValues(alpha: 0.38),
          elevation: 0,
          textStyle: textTheme.labelLargeEmphasized,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(shapes.medium),
          ),
        ),
      ),

      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStatePropertyAll<Color>(scheme.onSurfaceVariant),
          overlayColor: WidgetStatePropertyAll<Color>(
            scheme.onSurface.withValues(alpha: 0.08),
          ),
          elevation: const WidgetStatePropertyAll<double>(0),
          shape: WidgetStatePropertyAll<OutlinedBorder>(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(shapes.full)),
          ),
        ),
      ),

      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainerHigh,
        selectedColor: scheme.secondaryContainer,
        disabledColor: scheme.surfaceContainerHighest,
        labelStyle: textTheme.labelLarge?.copyWith(color: scheme.onSurfaceVariant),
        secondaryLabelStyle: textTheme.labelLarge?.copyWith(
          color: scheme.onSecondaryContainer,
        ),
        side: BorderSide(color: scheme.outlineVariant),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(shapes.small),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        showCheckmark: false,
        elevation: 0,
        pressElevation: 0,
      ),

      scrollbarTheme: ScrollbarThemeData(
        thickness: const WidgetStatePropertyAll<double>(0),
        radius: Radius.circular(shapes.full),
        thumbColor: WidgetStatePropertyAll<Color>(
          scheme.outlineVariant.withValues(alpha: 0.0),
        ),
      ),

      extensions: const <ThemeExtension<dynamic>>[ExpressiveShapeTheme()],
    );
  }
}

/// Convenience accessors for the custom shape theme.
extension ExpressiveThemeContext on BuildContext {
  ExpressiveShapeTheme get shapes =>
      Theme.of(this).extension<ExpressiveShapeTheme>() ??
      const ExpressiveShapeTheme();

  TextTheme get texts => Theme.of(this).textTheme;
}
