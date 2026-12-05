import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

class ThemeToggle extends StatelessWidget {
  const ThemeToggle({super.key, required this.onToggle});

  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return IconButton(
      tooltip: dark ? 'Switch to light mode' : 'Switch to dark mode',
      color: dark ? AppColors.white : AppColors.deepBlue,
      iconSize: 18,
      visualDensity: VisualDensity.compact,
      icon: Icon(dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
      onPressed: onToggle,
    );
  }
}
