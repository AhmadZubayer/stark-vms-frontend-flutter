import 'package:flutter/material.dart';

import '../../core/router/app_destination.dart';
import '../../theme/app_theme.dart';
import '../shared/fleet_menu.dart';

class AdminMenu extends StatelessWidget {
  const AdminMenu({super.key, required this.onSelected});

  final ValueChanged<AppDestination> onSelected;

  @override
  Widget build(BuildContext context) {
    return FleetMenu<AppDestination>(
      label: 'Account menu',
      options: {
        AppDestination.profile: AppDestination.profile.label,
        AppDestination.admin: AppDestination.admin.label,
      },
      onSelected: onSelected,
      child: CircleAvatar(
        radius: 17,
        backgroundColor: AppColors.deepBlue,
        foregroundColor: AppColors.white,
        child: const Text(
          'A',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
