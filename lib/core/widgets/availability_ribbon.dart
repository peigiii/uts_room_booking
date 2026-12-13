import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

enum RibbonSize { mini, medium, interactive }

class AvailabilityRibbon extends StatelessWidget {
  const AvailabilityRibbon({
    super.key,
    required this.busy,
    this.selected,
    this.nowMinute,
    this.size = RibbonSize.mini,
    this.onTapMinute,
    this.isKnown = true,
  });
  final List<({int start, int end})> busy;
  final ({int start, int end})? selected;
  final int? nowMinute;
  final RibbonSize size;
  final ValueChanged<int>? onTapMinute;
  final bool isKnown;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final height = size == RibbonSize.mini
          ? AppSpacing.ribbonHeight
          : size == RibbonSize.interactive
          ? AppSpacing.inputHeight
          : AppSpacing.slotHeight;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GestureDetector(
            onTapDown: onTapMinute == null || !isKnown
                ? null
                : (details) =>
                      onTapMinute!(480 + (details.localPosition.dx / constraints.maxWidth * 600).floor().clamp(0, 599)),
            child: SizedBox(
              height: height,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppSpacing.slotRadius),
                child: Stack(
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: isKnown ? AppColors.successSurface : AppColors.cancelledSurface,
                        borderRadius: BorderRadius.circular(AppSpacing.slotRadius),
                      ),
                      child: const SizedBox.expand(),
                    ),
                    for (final slot in isKnown ? busy : <({int start, int end})>[])
                      Positioned(
                        left: constraints.maxWidth * ((slot.start - 480).clamp(0, 600) / 600),
                        width: constraints.maxWidth * ((slot.end.clamp(480, 1080) - slot.start.clamp(480, 1080)) / 600),
                        top: 0,
                        bottom: 0,
                        child: const ColoredBox(color: AppColors.busy),
                      ),
                    if (isKnown && selected != null)
                      Positioned(
                        left: constraints.maxWidth * ((selected!.start - 480).clamp(0, 600) / 600),
                        width:
                            constraints.maxWidth *
                            ((selected!.end.clamp(480, 1080) - selected!.start.clamp(480, 1080)) / 600),
                        top: 0,
                        bottom: 0,
                        child: const ColoredBox(color: AppColors.primary),
                      ),
                    if (nowMinute case final minute?)
                      Positioned(
                        left: constraints.maxWidth * ((minute - 480).clamp(0, 600) / 600),
                        top: 0,
                        bottom: 0,
                        child: const VerticalDivider(
                          color: AppColors.amber,
                          thickness: AppSpacing.xs,
                          width: AppSpacing.xs,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (size != RibbonSize.mini) ...[
            const SizedBox(height: AppSpacing.xs),
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('08:00', style: AppTextStyles.caption),
                Text('13:00', style: AppTextStyles.caption),
                Text('18:00', style: AppTextStyles.caption),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            if (!isKnown)
              const Text('Availability unknown · Try again before booking', style: AppTextStyles.caption)
            else
              Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.xs,
                children: [
                  const _RibbonLegend(color: AppColors.successSurface, label: 'Free'),
                  const _RibbonLegend(color: AppColors.busy, label: 'Unavailable'),
                  if (selected != null) const _RibbonLegend(color: AppColors.primary, label: 'Selected'),
                ],
              ),
          ],
        ],
      );
    },
  );
}

class _RibbonLegend extends StatelessWidget {
  const _RibbonLegend({required this.color, required this.label});
  final Color color;
  final String label;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      ExcludeSemantics(
        child: Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            border: Border.all(color: AppColors.muted),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
      const SizedBox(width: AppSpacing.xs),
      Text(label, style: AppTextStyles.caption),
    ],
  );
}
