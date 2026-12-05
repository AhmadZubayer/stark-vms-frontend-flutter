import 'package:flutter/material.dart';

import '../../core/router/app_destination.dart';
import '../../theme/app_theme.dart';
import 'acrylic_surface.dart';
import 'admin_menu.dart';
import 'brand_wordmark.dart';

Future<AppDestination?> showMoreSheet(
  BuildContext context, {
  required AppDestination selected,
  required VoidCallback onThemeToggle,
}) {
  return showModalBottomSheet<AppDestination>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: AppColors.charcoal.withValues(alpha: 0.54),
    showDragHandle: false,
    sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
        ? AnimationStyle.noAnimation
        : null,
    builder: (context) {
      final theme = Theme.of(context);
      final dark = theme.brightness == Brightness.dark;
      return SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: AcrylicSurface(
          radius: BorderRadius.circular(28),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 34,
                  height: 4,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: (dark ? AppColors.white : AppColors.deepBlue)
                        .withValues(alpha: 0.36),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Expanded(child: BrandWordmark(fontSize: 18)),
                    const AdminMenu(),
                    const SizedBox(width: 6),
                    IconButton(
                      tooltip: 'Close menu',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Material(
                  type: MaterialType.transparency,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SwitchListTile(
                        dense: true,
                        title: Text(
                          'Dark mode',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium,
                        ),
                        secondary: Icon(
                          dark
                              ? Icons.dark_mode_outlined
                              : Icons.light_mode_outlined,
                          size: 19,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 6,
                        ),
                        minLeadingWidth: 28,
                        value: dark,
                        onChanged: (_) => onThemeToggle(),
                      ),
                      for (final destination in AppDestination.more)
                        ListTile(
                          dense: true,
                          leading: Icon(destination.icon, size: 19),
                          title: Text(
                            destination.label,
                            style: theme.textTheme.bodyMedium,
                          ),
                          selected: selected == destination,
                          selectedTileColor: AppColors.corporateBlue.withValues(
                            alpha: 0.20,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                          ),
                          onTap: () => Navigator.of(context).pop(destination),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
