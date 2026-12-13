import 'package:flutter/material.dart';

import '../theme/app_icons.dart';

import 'empty_state.dart';

class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.message, required this.onRetry, this.retryLabel = 'Try again'});
  final String message;
  final VoidCallback onRetry;
  final String retryLabel;
  @override
  Widget build(BuildContext context) => EmptyState(
    message: 'Something went wrong',
    description: message,

    action: FilledButton.icon(onPressed: onRetry, icon: const Icon(AppIcons.refresh), label: Text(retryLabel)),
  );
}
