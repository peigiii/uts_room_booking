import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class RoomFilterChoices extends StatelessWidget {
  const RoomFilterChoices({
    super.key,
    required this.title,
    required this.values,
    required this.selected,
    required this.onChanged,
  });
  final String title;
  final Iterable<String> values;
  final String? selected;
  final ValueChanged<String?> onChanged;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: AppTextStyles.label),
      Wrap(
        spacing: AppSpacing.sm,
        children: [
          for (final value in values.toSet().toList()..sort())
            ChoiceChip(
              label: Text(value),
              selected: selected == value,
              onSelected: (_) => onChanged(selected == value ? null : value),
            ),
        ],
      ),
      const SizedBox(height: AppSpacing.lg),
    ],
  );
}
