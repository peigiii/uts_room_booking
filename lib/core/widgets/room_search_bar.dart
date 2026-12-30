import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class RoomSearchBar extends StatelessWidget {
  const RoomSearchBar({
    super.key,
    required this.onChanged,
    required this.showMap,
    required this.mapSelected,
    required this.onMap,
    this.controller,
    this.onSubmitted,
  });
  final ValueChanged<String> onChanged;
  final bool showMap, mapSelected;
  final VoidCallback onMap;
  final TextEditingController? controller;
  final VoidCallback? onSubmitted;

  Widget _field() => TextField(
    controller: controller,
    textInputAction: TextInputAction.search,
    onSubmitted: (_) {
      onSubmitted?.call();
      FocusManager.instance.primaryFocus?.unfocus();
    },
    decoration: InputDecoration(
      labelText: 'Search rooms',
      hintText: 'Room or building',
      prefixIcon: const Icon(AppIcons.search),
      suffixIcon: controller?.text.isNotEmpty == true
          ? IconButton(
              tooltip: 'Clear search',
              icon: const Icon(AppIcons.close),
              onPressed: () {
                controller!.clear();
                onChanged('');
              },
            )
          : null,
    ),
    onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
    onChanged: onChanged,
  );
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: controller == null
            ? _field()
            : ValueListenableBuilder<TextEditingValue>(
                valueListenable: controller!,
                builder: (_, value, child) => _field(),
              ),
      ),
      if (showMap) ...[
        const SizedBox(width: AppSpacing.sm),
        IconButton.filledTonal(
          tooltip: 'Campus map',
          onPressed: mapSelected ? null : onMap,
          icon: const Icon(AppIcons.map),
          style: IconButton.styleFrom(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSpacing.inputRadius)),
          ),
        ),
      ],
    ],
  );
}
