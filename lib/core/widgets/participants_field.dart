import 'package:flutter/material.dart';

import '../theme/app_icons.dart';

import 'package:flutter/services.dart';

class ParticipantsField extends StatelessWidget {
  const ParticipantsField({super.key, required this.controller, required this.capacity, required this.enabled});
  final TextEditingController controller;
  final int capacity;
  final bool enabled;
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<TextEditingValue>(
    valueListenable: controller,
    builder: (context, value, _) => Row(
      children: [
        Expanded(
          child: TextFormField(
            controller: controller,
            enabled: enabled,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: 'Participants (required)',
              helperText: 'Include yourself · Up to $capacity people',
            ),
            validator: (value) {
              final n = int.tryParse(value?.trim() ?? '');
              return n == null || n < 1 || n > capacity ? 'Choose 1 to $capacity participants' : null;
            },
          ),
        ),
        IconButton(
          tooltip: 'Remove participant',
          onPressed: !enabled || (int.tryParse(value.text) ?? 1) <= 1
              ? null
              : () {
                  final n = int.tryParse(controller.text) ?? 1;
                  if (n > 1) controller.text = '${n - 1}';
                },
          icon: const Icon(AppIcons.remove),
        ),
        IconButton(
          tooltip: 'Add participant',
          onPressed: !enabled || (int.tryParse(value.text) ?? 1) >= capacity
              ? null
              : () {
                  final n = int.tryParse(controller.text) ?? 1;
                  if (n < capacity) controller.text = '${n + 1}';
                },
          icon: const Icon(AppIcons.add),
        ),
      ],
    ),
  );
}
