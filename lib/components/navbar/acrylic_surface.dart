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
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        color: dark
            ? AppColors.darkMainBackground.withValues(alpha: .88)
            : AppColors.white.withValues(alpha: .80),
        border: Border.all(
          color: dark
              ? AppColors.white.withValues(alpha: .16)
              : AppColors.charcoal.withValues(alpha: .12),
        ),
      ),
      child: ClipRRect(borderRadius: radius, child: child),
    );
  }
}
