import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class AppLoading extends StatelessWidget {
  const AppLoading({super.key});
  @override
  Widget build(BuildContext context) => const Center(
    child: Padding(
      padding: EdgeInsets.all(AppSpacing.xl),
      child: CircularProgressIndicator(semanticsLabel: 'Loading'),
    ),
  );
}
