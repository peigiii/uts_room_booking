import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

enum SlotState { free, busy, scheduledClass, selected, unknown }

class TimeSlotChip extends StatelessWidget {
  const TimeSlotChip({
    super.key,
    required this.label,
    required this.state,
    this.statusLabel,
    this.onTap,
    this.joinLeft = false,
    this.joinRight = false,
    this.verticalJoin = false,
  });
  final String label;
  final String? statusLabel;
  final SlotState state;
  final VoidCallback? onTap;
  final bool joinLeft, joinRight;
  final bool verticalJoin;
  @override
  Widget build(BuildContext context) {
    final selected = state == SlotState.selected;
    final disabled = state == SlotState.busy || state == SlotState.scheduledClass || state == SlotState.unknown;
    final foreground = selected
        ? AppColors.surface
        : disabled
        ? AppColors.muted
        : AppColors.heading;
    return MergeSemantics(
      child: Semantics(
        selected: selected,
        button: true,
        enabled: !disabled,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.buttonHeight),
          child: Material(
            color: selected
                ? AppColors.primary
                : state == SlotState.scheduledClass
                ? AppColors.classSurface
                : disabled
                ? AppColors.tonal
                : AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: verticalJoin
                  ? BorderRadius.vertical(
                      top: Radius.circular(joinLeft ? 4 : AppSpacing.slotRadius),
                      bottom: Radius.circular(joinRight ? 4 : AppSpacing.slotRadius),
                    )
                  : BorderRadius.horizontal(
                      left: Radius.circular(joinLeft ? 4 : AppSpacing.slotRadius),
                      right: Radius.circular(joinRight ? 4 : AppSpacing.slotRadius),
                    ),
              side: selected || disabled ? BorderSide.none : const BorderSide(color: AppColors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: disabled ? null : onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.md),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            label,
                            textAlign: TextAlign.start,
                            style: AppTextStyles.label.copyWith(color: foreground),
                          ),
                        ),
                        if (selected) ...[
                          const SizedBox(width: 4),
                          const ExcludeSemantics(
                            child: CircleAvatar(
                              radius: 10,
                              backgroundColor: AppColors.dateAccent,
                              child: Icon(AppIcons.check, size: 14, color: AppColors.onDateAccent),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (statusLabel != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        statusLabel!,
                        textAlign: TextAlign.start,
                        style: AppTextStyles.caption.copyWith(
                          color: selected
                              ? AppColors.onHeroMuted
                              : state == SlotState.scheduledClass
                              ? AppColors.classText
                              : disabled
                              ? AppColors.muted
                              : AppColors.success,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
