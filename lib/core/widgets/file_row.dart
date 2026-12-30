import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

enum FileRowState { ready, uploading, uploaded, error }

class FileRow extends StatelessWidget {
  const FileRow({
    super.key,
    required this.name,
    required this.size,
    this.state = FileRowState.ready,
    this.progress,
    this.error,
    this.onRemove,
  });
  final String name, size;
  final FileRowState state;
  final double? progress;
  final String? error;
  final VoidCallback? onRemove;
  @override
  Widget build(BuildContext context) => ListTile(
    leading: const Icon(AppIcons.document),
    title: Text(name, style: AppTextStyles.label),
    subtitle: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(size, style: AppTextStyles.caption),
        if (state == FileRowState.uploaded)
          Text('Uploaded', style: AppTextStyles.caption.copyWith(color: AppColors.success)),
        if (state == FileRowState.uploading) LinearProgressIndicator(value: progress),
        if (error != null) Text(error!, style: AppTextStyles.error),
      ],
    ),
    trailing: state == FileRowState.uploaded
        ? const Icon(AppIcons.checkCircle, color: AppColors.success, semanticLabel: 'Uploaded')
        : onRemove == null
        ? null
        : IconButton(tooltip: 'Remove $name', onPressed: onRemove, icon: const Icon(AppIcons.close)),
  );
}
