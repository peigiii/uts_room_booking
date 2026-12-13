import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class BrandPageTitle extends StatelessWidget {
  const BrandPageTitle(this.title, {super.key, this.compact = false});
  final String title;
  final bool compact;
  @override
  Widget build(BuildContext context) =>
      Semantics(header: true, child: Text(title, style: AppTextStyles.editorialHeading));
}

class ContextNote extends StatelessWidget {
  const ContextNote({super.key, required this.message, this.color = AppColors.primaryContainer, this.icon});
  final String message;
  final Color color;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.md),
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(AppSpacing.inputRadius)),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (icon != null) ...[
          ExcludeSemantics(child: Icon(icon, size: 18, color: AppColors.heading)),
          const SizedBox(width: AppSpacing.sm),
        ],
        Expanded(child: Text(message, style: AppTextStyles.decision)),
      ],
    ),
  );
}

class PillTabBar extends StatelessWidget implements PreferredSizeWidget {
  const PillTabBar({super.key, required this.tabs, this.onTap});
  final List<Widget> tabs;
  final ValueChanged<int>? onTap;
  @override
  Size get preferredSize => const Size.fromHeight(64);
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.sm),
    padding: const EdgeInsets.all(AppSpacing.xs),
    decoration: BoxDecoration(color: AppColors.tonal, borderRadius: BorderRadius.circular(AppSpacing.radius)),
    child: TabBar(onTap: onTap, tabs: tabs),
  );
}

class PageIntro extends StatelessWidget {
  const PageIntro({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    this.showEyebrow = false,
  });
  final String eyebrow, title, subtitle;
  final bool showEyebrow;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.xl),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showEyebrow) ...[Text(eyebrow, style: AppTextStyles.caption), const SizedBox(height: AppSpacing.xs)],
        Semantics(header: true, child: Text(title, style: AppTextStyles.editorialHeading)),
        const SizedBox(height: AppSpacing.sm),
        Text(subtitle, style: AppTextStyles.bodyMuted),
      ],
    ),
  );
}

class DetailSection extends StatelessWidget {
  const DetailSection({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
    this.color = AppColors.surface,
  });
  final String title;
  final IconData icon;
  final Widget child;
  final Color color;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.xl),
    child: Container(
      padding: color == AppColors.surface ? EdgeInsets.zero : const EdgeInsets.all(AppSpacing.md),
      decoration: color == AppColors.surface
          ? null
          : BoxDecoration(color: color, borderRadius: BorderRadius.circular(AppSpacing.radius)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: Text(title, style: AppTextStyles.heading)),
          const SizedBox(height: AppSpacing.sm),
          child,
        ],
      ),
    ),
  );
}

class DetailRow extends StatelessWidget {
  const DetailRow({super.key, required this.label, required this.value});
  final String label, value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.md),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.caption),
        const SizedBox(height: AppSpacing.xs),
        Text(value, style: AppTextStyles.body),
      ],
    ),
  );
}

class PageActionBar extends StatelessWidget {
  const PageActionBar({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(color: Colors.transparent),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screenMargin,
          AppSpacing.md,
          AppSpacing.screenMargin,
          AppSpacing.md + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: child,
      ),
    ),
  );
}
