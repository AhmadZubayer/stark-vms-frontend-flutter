import 'dart:ui';

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

class AcrylicSurface extends StatelessWidget {
  const AcrylicSurface({
    super.key,
    required this.child,
    this.radius = const BorderRadius.all(Radius.circular(999)),
  });

  final Widget child;
  final BorderRadius radius;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final glass = dark
        ? [
            AppColors.darkCard.withValues(alpha: 0.92),
            AppColors.deepBlue.withValues(alpha: 0.54),
            AppColors.darkCard.withValues(alpha: 0.92),
          ]
        : [
            AppColors.white.withValues(alpha: 0.84),
            AppColors.corporateBlue.withValues(alpha: 0.24),
            AppColors.softGray.withValues(alpha: 0.90),
          ];

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: AppColors.deepBlue.withValues(alpha: dark ? 0.26 : 0.13),
            blurRadius: 32,
            offset: const Offset(0, 12),
          ),
          BoxShadow(
            color: AppColors.charcoal.withValues(alpha: dark ? 0.40 : 0.08),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: AppColors.white.withValues(alpha: dark ? 0.20 : 0.88),
                width: 1.5,
              ),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: glass,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
