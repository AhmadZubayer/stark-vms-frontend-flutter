import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/network/fleet_scope.dart';
import '../../features/admin/notifications_panel.dart';
import '../../features/documents/data/document_repository.dart';
import '../../theme/app_theme.dart';

Future<void> showNotifications(
  BuildContext context, {
  bool fromBottom = false,
}) {
  final repository = DocumentRepository(FleetScope.of(context));
  final overlay =
      Navigator.of(
            context,
            rootNavigator: true,
          ).overlay!.context.findRenderObject()!
          as RenderBox;
  final anchor = context.findRenderObject()! as RenderBox;
  final position = anchor.localToGlobal(Offset.zero, ancestor: overlay);
  final reduced = MediaQuery.disableAnimationsOf(context);
  final width = math.min(400.0, overlay.size.width - 24);
  final left = (position.dx + anchor.size.width - width).clamp(
    12.0,
    overlay.size.width - width - 12,
  );
  final edge = fromBottom
      ? overlay.size.height - position.dy + 8
      : position.dy + anchor.size.height + 8;
  final height = math.max(
    0.0,
    math.min(480.0, overlay.size.height - edge - 12),
  );

  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close notifications',
    barrierColor: AppColors.charcoal.withValues(alpha: .12),
    transitionDuration: reduced
        ? Duration.zero
        : const Duration(milliseconds: 190),
    pageBuilder: (context, _, _) => Stack(
      children: [
        Positioned(
          left: left,
          top: fromBottom ? null : edge,
          bottom: fromBottom ? edge : null,
          width: width,
          height: height,
          child: Material(
            color: Theme.of(context).colorScheme.surface,
            elevation: 12,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: NotificationsPanel(repository: repository),
          ),
        ),
      ],
    ),
    transitionBuilder: (_, animation, _, child) {
      final motion = animation.drive(CurveTween(curve: Curves.easeOutCubic));
      return FadeTransition(
        opacity: motion,
        child: SlideTransition(
          position: Tween(
            begin: Offset(0, fromBottom ? .018 : -.018),
            end: Offset.zero,
          ).animate(motion),
          child: child,
        ),
      );
    },
  );
}

class NotificationBell extends StatelessWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return IconButton(
      tooltip: 'Notifications',
      iconSize: 18,
      visualDensity: VisualDensity.compact,
      color: dark ? AppColors.white : AppColors.deepBlue,
      icon: const Icon(Icons.notifications_none_rounded),
      onPressed: () => showNotifications(context),
    );
  }
}
