import 'package:flutter/material.dart';

abstract final class AppColors {
  static final roomScrim = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [heading.withValues(alpha: 0), heading.withValues(alpha: 0.7)],
  );
  // Adapted from the shared Figma SmartRoom boards: ink, warm grey,
  // lavender context and mint success. Native controls retain readable contrast.
  static const primary = Color(0xFF19191C);
  static const heading = Color(0xFF222125);
  static const background = Color(0xFFFFFFFF);
  static const border = Color(0xFFE8E6E3);
  static const controlBorder = Color(0xFF89868F);
  static const navigationAccent = Color(0xFFAD485B);
  static const dateAccent = Color(0xFFF16B70);
  static const onDateAccent = Color(0xFF3C1018);
  static const dateAccentText = Color(0xFFAD3947);
  static const dateAccentSurface = Color(0xFFFBE8EA);
  static const dateLavenderGlow = Color(0xFFEFECF6);
  static const dateRoseGlow = Color(0xFFFFF0EF);
  static const hero = Color(0xFF19191C);
  static const onHeroMuted = Color(0xFFE6E1EB);
  static const brandTint = Color(0xFFF5F3F0);
  static const classSurface = Color(0xFFF0ECF6);
  static const classText = Color(0xFF685277);
  static const surface = Color(0xFFFFFFFF);
  static const tonal = Color(0xFFF4F3F0);
  static const disabledSurface = Color(0xFFE9E7E5);
  static const disabledText = Color(0xFF66636B);
  static const muted = Color(0xFF66636B);
  static const busy = Color(0xFFD9D6DB);
  static const amber = Color(0xFFF2A900);
  static const amberSurface = Color(0xFFFFF1CC);
  static const pendingText = Color(0xFF625078);
  static const pendingSurface = Color(0xFFEBE5F5);
  static const primaryContainer = Color(0xFFEBE5F5);
  static const onPrimaryContainer = Color(0xFF352C43);
  static const success = Color(0xFF216452);
  static const successSurface = Color(0xFFDDF1E9);
  static const dangerSurface = Color(0xFFFCE4E1);
  static const danger = Color(0xFFB3261E);
  static const cancelled = Color(0xFF64616A);
  static const cancelledSurface = Color(0xFFF0EEEC);
  static const completed = Color(0xFF315C54);
  static const completedSurface = Color(0xFFDEF0E8);
  static const skeleton = Color(0xFFECE9E6);
}
