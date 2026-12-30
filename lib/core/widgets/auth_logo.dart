import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class AuthLogo extends StatelessWidget {
  const AuthLogo({super.key});
  @override
  Widget build(BuildContext context) => Center(
    child: ClipRRect(
      borderRadius: BorderRadius.circular(AppSpacing.authLogoRadius),
      child: Image.asset(
        'assets/logo.png',
        width: AppSpacing.authLogoSize,
        height: AppSpacing.authLogoSize,
        fit: BoxFit.contain,
        semanticLabel: 'UTS SmartRoom logo',
      ),
    ),
  );
}
