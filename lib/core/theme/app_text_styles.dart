import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Platform font; no network font loading or external font dependency.
abstract final class AppTextStyles {
  /// Editorial display type is reserved for short landing-page headlines.
  /// Bundled DM Serif Display keeps typography consistent across platforms.
  static const editorial = TextStyle(
    fontFamily: 'DMSerifDisplay',
    fontFamilyFallback: ['serif'],
    fontSize: 36,
    height: 1.12,
    letterSpacing: -1.1,
    fontWeight: FontWeight.w400,
    color: AppColors.heading,
  );

  static const editorialHeading = TextStyle(
    fontFamily: 'DMSerifDisplay',
    fontSize: 28,
    height: 1.15,
    letterSpacing: -.6,
    fontWeight: FontWeight.w400,
    color: AppColors.heading,
  );

  static const editorialSection = TextStyle(
    fontFamily: 'DMSerifDisplay',
    fontSize: 22,
    height: 1.2,
    letterSpacing: -.3,
    fontWeight: FontWeight.w400,
    color: AppColors.heading,
  );

  static const pageTitle = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontSize: 22,
    height: 1.25,
    letterSpacing: -0.4,
    fontWeight: FontWeight.w600,
    color: AppColors.heading,
  );
  static const eyebrow = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontSize: 11,
    height: 1.5,
    letterSpacing: 1.5,
    fontWeight: FontWeight.w600,
    color: AppColors.muted,
  );
  static const notificationRead = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w400,
    color: AppColors.heading,
  );
  static const homeHero = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontSize: 20,
    height: 1.4,
    fontWeight: FontWeight.w600,
    color: AppColors.surface,
  );
  static const display = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontSize: 32,
    height: 1.25,
    fontWeight: FontWeight.w600,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static const mapAttribution = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontSize: 12,
    color: AppColors.heading,
    backgroundColor: AppColors.surface,
  );
  static const title = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontSize: 20,
    height: 1.4,
    fontWeight: FontWeight.w600,
    color: AppColors.heading,
  );
  static const heading = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontSize: 20,
    height: 1.4,
    fontWeight: FontWeight.w600,
  );
  static const section = heading;
  static const taskTime = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontSize: 22,
    height: 1.35,
    fontWeight: FontWeight.w600,
    color: AppColors.heading,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static const roomTitle = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontSize: 16,
    height: 22 / 16,
    fontWeight: FontWeight.w600,
    color: AppColors.heading,
  );
  static const decision = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontSize: 14,
    height: 1.45,
    color: AppColors.heading,
  );
  static const cardTitle = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w600,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static const label = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w600,
  );
  static const body = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontSize: 14,
    height: 20 / 14,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static const bodyMuted = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontSize: 14,
    height: 20 / 14,
    color: AppColors.muted,
  );
  static const caption = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontSize: 12,
    height: 16 / 12,
    color: AppColors.muted,
  );
  static const error = TextStyle(fontFamily: 'PlusJakartaSans', fontSize: 13, color: AppColors.danger);
}
