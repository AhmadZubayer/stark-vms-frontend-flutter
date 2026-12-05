import 'package:flutter/material.dart';

import '../../core/router/app_destination.dart';
import '../../theme/app_theme.dart';
import 'acrylic_surface.dart';
import 'more_sheet.dart';
import 'notification_bell.dart';

class MobileNavbar extends StatelessWidget {
  const MobileNavbar({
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
    const destinations = AppDestination.mobile;
    final index = destinations.indexOf(selected);
    final activeIndex = index < 0 ? destinations.length : index;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 300);

    return AcrylicSurface(
      key: const ValueKey('mobile-navbar'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: SizedBox(
          height: 48,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final cell = constraints.maxWidth / (destinations.length + 1);
              return Stack(
                children: [
                  AnimatedPositionedDirectional(
                    key: const ValueKey('mobile-selection'),
                    duration: duration,
                    curve: Curves.easeInOutCubic,
                    start: cell * activeIndex + 3,
                    width: cell - 6,
                    top: 1,
                    bottom: 1,
                    child: const DecoratedBox(
                      decoration: ShapeDecoration(
                        shape: StadiumBorder(),
                        color: AppColors.deepBlue,
                      ),
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < destinations.length; i++)
                        _MobileNavButton(
                          label: destinations[i].label,
                          shortLabel:
                              destinations[i] == AppDestination.liveVehicles
                              ? 'Live'
                              : null,
                          icon: destinations[i].icon,
                          selected: i == activeIndex,
                          dark: dark,
                          onPressed: () => onSelected(destinations[i]),
                        ),
                      _MobileNavButton(
                        label: 'More',
                        icon: Icons.apps_rounded,
                        selected: activeIndex == destinations.length,
                        dark: dark,
                        onPressed: () async {
                          final destination = await showMoreSheet(
                            context,
                            selected: selected,
                            onThemeToggle: onThemeToggle,
                          );
                          if (context.mounted && destination != null) {
                            if (destination == AppDestination.notifications) {
                              await showNotifications(
                                context,
                                fromBottom: true,
                              );
                            } else {
                              onSelected(destination);
                            }
                          }
                        },
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _MobileNavButton extends StatelessWidget {
  const _MobileNavButton({
    required this.label,
    this.shortLabel,
    required this.icon,
    required this.selected,
    required this.dark,
    required this.onPressed,
  });

  final String label;
  final String? shortLabel;
  final IconData icon;
  final bool selected;
  final bool dark;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        selected: selected,
        child: Tooltip(
          message: label,
          child: TextButton(
            style: TextButton.styleFrom(
              foregroundColor: selected || dark
                  ? AppColors.white
                  : AppColors.deepBlue,
              padding: const EdgeInsets.symmetric(horizontal: 2),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                height: 1.1,
              ),
            ),
            onPressed: onPressed,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 19),
                const SizedBox(height: 3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(shortLabel ?? label),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
