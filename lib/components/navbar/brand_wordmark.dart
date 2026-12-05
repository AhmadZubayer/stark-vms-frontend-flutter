import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

class BrandWordmark extends StatelessWidget {
  const BrandWordmark({super.key, this.fontSize = 24});

  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Text.rich(
      const TextSpan(
        text: 'StarkVMS ',
        children: [
          TextSpan(
            text: 'V2',
            style: TextStyle(color: AppColors.corporateBlue),
          ),
        ],
      ),
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.6,
        color: dark ? AppColors.white : AppColors.deepBlue,
      ),
      maxLines: 1,
    );
  }
}
