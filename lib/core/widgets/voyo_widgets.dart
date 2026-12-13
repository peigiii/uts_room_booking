import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Shared canvas used by the original Voyo-inspired app pages and overlays.
class VoyoCanvas extends StatelessWidget {
  const VoyoCanvas({super.key, required this.child});
  final Widget child;

  static const gradient = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [AppColors.dateLavenderGlow, AppColors.surface, AppColors.surface, AppColors.dateRoseGlow],
    stops: [0, .34, .68, 1],
  );

  @override
  Widget build(BuildContext context) {
    if (context.dependOnInheritedWidgetOfExactType<_VoyoCanvasScope>() != null) return child;
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: gradient),
      child: _VoyoCanvasScope(child: child),
    );
  }
}

class _VoyoCanvasScope extends InheritedWidget {
  const _VoyoCanvasScope({required super.child});
  @override
  bool updateShouldNotify(_VoyoCanvasScope oldWidget) => false;
}

class VoyoScaffold extends StatelessWidget {
  const VoyoScaffold({
    super.key,
    this.appBar,
    this.body,
    this.bottomNavigationBar,
    this.floatingActionButton,
    this.resizeToAvoidBottomInset,
  });
  final PreferredSizeWidget? appBar;
  final Widget? body, bottomNavigationBar, floatingActionButton;
  final bool? resizeToAvoidBottomInset;

  @override
  Widget build(BuildContext context) => VoyoCanvas(
    child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: appBar == null
          ? null
          : PreferredSize(
              preferredSize: appBar!.preferredSize,
              child: IconButtonTheme(
                data: IconButtonThemeData(
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.surface,
                    foregroundColor: AppColors.heading,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    side: const BorderSide(color: AppColors.border),
                    minimumSize: const Size(48, 48),
                  ),
                ),
                child: appBar!,
              ),
            ),
      body: body,
      bottomNavigationBar: bottomNavigationBar,
      floatingActionButton: floatingActionButton,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
    ),
  );
}

class VoyoSurface extends StatelessWidget {
  const VoyoSurface({
    super.key,
    required this.child,
    this.color = AppColors.surface,
    this.padding = const EdgeInsets.all(16),
  });
  final Widget child;
  final Color color;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(AppSpacing.radius),
      boxShadow: AppTheme.surfaceShadow,
    ),
    child: child,
  );
}

/// Keeps the native FilledButton interaction and existing handlers.
class VoyoAction extends StatelessWidget {
  const VoyoAction({super.key, required this.onPressed, required this.child, this.style});
  final VoidCallback? onPressed;
  final Widget child;
  final ButtonStyle? style;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onPressed,
    style: style,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(child: child),
        const SizedBox(width: 12),
        ExcludeSemantics(
          child: Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: onPressed == null ? AppColors.border : AppColors.dateAccent,
              shape: BoxShape.circle,
            ),
            child: Icon(
              AppIcons.arrowForward,
              size: 16,
              color: onPressed == null ? AppColors.disabledText : AppColors.onDateAccent,
            ),
          ),
        ),
      ],
    ),
  );
}
