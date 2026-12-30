import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_icons.dart';
import 'app_spacing.dart';
import 'app_text_styles.dart';

export 'app_colors.dart';
export 'app_icons.dart';
export 'app_spacing.dart';
export 'app_text_styles.dart';

class AppTheme {
  static final surfaceShadow = [
    BoxShadow(color: AppColors.heading.withValues(alpha: .045), blurRadius: 24, offset: const Offset(0, 8)),
  ];
  static const imageFadeDuration = Duration(milliseconds: 200);
  static const skeletonPulseDuration = Duration(milliseconds: 1000);
  static const skeletonMinOpacity = 0.55;
  static final destructiveButtonStyle = FilledButton.styleFrom(
    backgroundColor: AppColors.danger,
    foregroundColor: AppColors.surface,
  );
  static final roomHeaderIconStyle = IconButton.styleFrom(
    backgroundColor: AppColors.heading.withValues(alpha: 0.35),
    foregroundColor: AppColors.surface,
    shape: const CircleBorder(),
  );
  static ThemeData get lightTheme {
    final scheme = ColorScheme.fromSeed(seedColor: AppColors.primary).copyWith(
      primary: AppColors.primary,
      onPrimary: AppColors.surface,
      primaryContainer: AppColors.primaryContainer,
      onPrimaryContainer: AppColors.onPrimaryContainer,
      secondary: AppColors.primary,
      secondaryContainer: AppColors.primaryContainer,
      onSecondaryContainer: AppColors.onPrimaryContainer,
      surface: AppColors.surface,
      onSurface: AppColors.heading,
      surfaceContainerHighest: AppColors.tonal,
      outline: AppColors.controlBorder,
      outlineVariant: AppColors.border,
      error: AppColors.danger,
    );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSpacing.radius),
      side: const BorderSide(color: AppColors.border),
    );
    final button = ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled) ? AppColors.disabledSurface : null,
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled) ? AppColors.disabledText : null,
      ),
      iconSize: const WidgetStatePropertyAll(AppIcons.actionSize),
      minimumSize: const WidgetStatePropertyAll(Size(48, AppSpacing.buttonHeight)),
      padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md)),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSpacing.buttonRadius)),
      ),
      textStyle: WidgetStatePropertyAll(AppTextStyles.label.copyWith(fontFamily: 'PlusJakartaSans')),
      tapTargetSize: MaterialTapTargetSize.padded,
    );
    return ThemeData(
      useMaterial3: true,
      iconTheme: const IconThemeData(size: AppIcons.size, color: AppColors.heading),
      fontFamily: 'PlusJakartaSans',
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: AppColors.primary,
        selectionHandleColor: AppColors.primary,
        selectionColor: AppColors.primary.withValues(alpha: 0.18),
      ),
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.background,
      textTheme: const TextTheme(
        headlineMedium: AppTextStyles.title,
        headlineSmall: AppTextStyles.heading,
        titleLarge: AppTextStyles.section,
        titleMedium: AppTextStyles.label,
        bodyLarge: AppTextStyles.body,
        bodyMedium: AppTextStyles.body,
        bodySmall: AppTextStyles.caption,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.heading,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: AppTextStyles.roomTitle.copyWith(color: AppColors.heading, fontFamily: 'PlusJakartaSans'),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 1,
        shadowColor: AppColors.heading.withValues(alpha: .10),
        surfaceTintColor: Colors.transparent,
        margin: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        shape: shape,
        clipBehavior: Clip.antiAlias,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: button.copyWith(
          elevation: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.disabled) ? 0 : 2),
          shadowColor: WidgetStatePropertyAll(AppColors.heading.withValues(alpha: .20)),
          textStyle: WidgetStatePropertyAll(AppTextStyles.cardTitle.copyWith(fontFamily: 'PlusJakartaSans')),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: AppSpacing.navHeight,
        indicatorColor: Colors.transparent,
        backgroundColor: AppColors.surface,
        elevation: 0,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected) ? AppColors.navigationAccent : AppColors.muted,
            size: AppIcons.size,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => AppTextStyles.caption.copyWith(
            fontFamily: 'PlusJakartaSans',
            color: states.contains(WidgetState.selected) ? AppColors.navigationAccent : AppColors.muted,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      searchBarTheme: SearchBarThemeData(
        backgroundColor: const WidgetStatePropertyAll(AppColors.surface),
        elevation: const WidgetStatePropertyAll(0),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
            side: const BorderSide(color: AppColors.controlBorder),
          ),
        ),
        constraints: const BoxConstraints(minHeight: AppSpacing.inputHeight),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: button.copyWith(
          side: WidgetStateProperty.resolveWith(
            (states) =>
                BorderSide(color: states.contains(WidgetState.disabled) ? AppColors.border : AppColors.controlBorder),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: button.copyWith(
          minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
          backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled)
                ? AppColors.muted.withValues(alpha: AppSpacing.disabledOpacity)
                : AppColors.primary,
          ),
        ),
      ),
      iconButtonTheme: const IconButtonThemeData(
        style: ButtonStyle(
          iconSize: WidgetStatePropertyAll(AppIcons.actionSize),
          minimumSize: WidgetStatePropertyAll(Size(48, 48)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        hintStyle: AppTextStyles.bodyMuted,
        labelStyle: AppTextStyles.bodyMuted,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppSpacing.inputRadius)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
          borderSide: const BorderSide(color: AppColors.controlBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
          borderSide: const BorderSide(color: AppColors.danger, width: 2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
          borderSide: const BorderSide(color: AppColors.danger, width: 2),
        ),
        contentPadding: const EdgeInsets.all(AppSpacing.lg),
        errorMaxLines: 3,
        helperMaxLines: 3,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.tonal,
        selectedColor: AppColors.primaryContainer,
        checkmarkColor: AppColors.primary,
        labelStyle: AppTextStyles.caption.copyWith(color: AppColors.heading),
        labelPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSpacing.screenMargin)),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs, vertical: AppSpacing.xs),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: AppColors.surface,
        unselectedLabelColor: AppColors.muted,
        labelStyle: AppTextStyles.label,
        unselectedLabelStyle: AppTextStyles.label,
        dividerColor: Colors.transparent,
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
          border: Border.all(color: AppColors.border),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppSpacing.sheetRadius)),
        ),
        clipBehavior: Clip.antiAlias,
        showDragHandle: true,
      ),
      dialogTheme: DialogThemeData(
        titleTextStyle: AppTextStyles.editorialSection,
        contentTextStyle: AppTextStyles.body.copyWith(color: AppColors.heading, fontFamily: 'PlusJakartaSans'),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSpacing.dialogRadius)),
        backgroundColor: AppColors.background,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: shape,
        backgroundColor: AppColors.heading,
        contentTextStyle: AppTextStyles.body.copyWith(color: AppColors.surface, fontFamily: 'PlusJakartaSans'),
        actionTextColor: AppColors.primaryContainer,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.primary),
      dividerTheme: const DividerThemeData(color: AppColors.border, space: AppSpacing.xl),
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          ...const PageTransitionsTheme().builders,
          TargetPlatform.android: const _ShortPageTransitionsBuilder(),
          TargetPlatform.windows: const _ShortPageTransitionsBuilder(),
          TargetPlatform.linux: const _ShortPageTransitionsBuilder(),
        },
      ),
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
    );
  }
}

/// Material route with a short fade transition.
class _ShortPageTransitionsBuilder extends FadeForwardsPageTransitionsBuilder {
  const _ShortPageTransitionsBuilder();
  @override
  Duration get transitionDuration => const Duration(milliseconds: 220);
}
