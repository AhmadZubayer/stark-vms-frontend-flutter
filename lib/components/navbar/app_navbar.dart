import 'package:flutter/material.dart';

import '../../core/router/app_destination.dart';
import 'acrylic_surface.dart';
import 'admin_menu.dart';
import 'brand_wordmark.dart';
import 'nav_pill_menu.dart';
import 'notification_bell.dart';
import 'theme_toggle.dart';

class AppNavbar extends StatelessWidget {
  const AppNavbar({
    super.key,
    required this.selected,
    required this.onSelected,
    required this.onThemeToggle,
  });

  final AppDestination selected;
  final ValueChanged<AppDestination> onSelected;
  final VoidCallback onThemeToggle;

  @override
  Widget build(BuildContext context) {
    return AcrylicSurface(
      key: const ValueKey('desktop-navbar'),
      child: SizedBox(
        height: 60,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              SizedBox(
                width: 136,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: TextButton(
                      onPressed: () => onSelected(AppDestination.overview),
                      child: const BrandWordmark(fontSize: 18),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: NavPillMenu(
                    selected: selected,
                    onSelected: onSelected,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const NotificationBell(),
              ThemeToggle(onToggle: onThemeToggle),
              const SizedBox(width: 6),
              AdminMenu(onSelected: onSelected),
            ],
          ),
        ),
      ),
    );
  }
}
