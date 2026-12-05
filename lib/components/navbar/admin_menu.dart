import 'package:flutter/material.dart';

import '../../core/network/fleet_scope.dart';
import '../../theme/app_theme.dart';
import '../shared/fleet_menu.dart';

class AdminMenu extends StatelessWidget {
  const AdminMenu({super.key});

  @override
  Widget build(BuildContext context) {
    final session = FleetScope.of(context).session;
    return FleetMenu<String>(
      label: 'Admin menu',
      options: const {'logout': 'Logout'},
      onSelected: (_) => session.close(),
      child: DecoratedBox(
        decoration: const ShapeDecoration(
          color: AppColors.deepBlue,
          shape: StadiumBorder(),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Text(
            'Admin',
            style: Theme.of(
              context,
            ).textTheme.labelMedium?.copyWith(color: AppColors.white),
          ),
        ),
      ),
    );
  }
}
