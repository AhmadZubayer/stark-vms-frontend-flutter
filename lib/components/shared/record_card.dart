import 'dart:async';

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import 'fleet_menu.dart';

class RecordAction {
  const RecordAction(this.label, this.run);
  final String label;
  final FutureOr<void> Function() run;
}

class RecordCard extends StatelessWidget {
  const RecordCard({
    super.key,
    required this.title,
    this.details = const [],
    this.status,
    this.actions = const [],
    this.onTap,
  });

  final String title;
  final List<String> details;
  final String? status;
  final List<RecordAction> actions;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final subtitle = details.where((value) => value.isNotEmpty).join('  ·  ');
    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      child: ListTile(
        dense: true,
        title: Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleSmall),
            if (status case final value?) StatusBadge(value),
          ],
        ),
        subtitle: subtitle.isEmpty ? null : Text(subtitle),
        onTap: onTap,
        trailing: actions.isEmpty
            ? null
            : FleetMenu<int>(
                label: 'Actions for $title',
                onSelected: (index) => runAction(context, actions[index].run),
                options: {
                  for (var index = 0; index < actions.length; index++)
                    index: actions[index].label,
                },
                child: const Padding(
                  padding: EdgeInsets.all(8),
                  child: Icon(Icons.more_horiz_rounded, size: 20),
                ),
              ),
      ),
    );
  }
}

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.status, {super.key, this.showDot = false});
  final String status;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final color = switch (status) {
      'ACTIVE' || 'COMPLETED' || 'VALID' => AppColors.green,
      'EXPIRED' || 'CANCELLED' => AppColors.red,
      'MAINTENANCE' ||
      'EXPIRING_SOON' ||
      'IN_PROGRESS' ||
      'SCHEDULED' => AppColors.deepBlue,
      _ => AppColors.charcoal,
    };
    final foreground = dark
        ? color == AppColors.deepBlue
              ? AppColors.corporateBlue
              : color == AppColors.charcoal
              ? AppColors.softGray
              : Color.lerp(color, AppColors.white, .45)!
        : color;
    final label = Text(
      status.replaceAll('_', ' ').toUpperCase(),
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
        color: foreground,
        fontWeight: FontWeight.w700,
      ),
    );
    if (!showDot) return label;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, size: 8, color: foreground),
        const SizedBox(width: 6),
        label,
      ],
    );
  }
}

String readable(String value) => value
    .split('_')
    .where((part) => part.isNotEmpty)
    .map((part) => '${part[0].toUpperCase()}${part.substring(1).toLowerCase()}')
    .join(' ');

Map<String, String> optionsOf(List<String> keys) => {
  for (final key in keys) key: readable(key),
};

Future<void> runAction(
  BuildContext context,
  FutureOr<void> Function() action,
) async {
  try {
    await action();
  } catch (error) {
    if (context.mounted) {
      showToast(context, '$error');
    }
  }
}

void showToast(BuildContext context, String message) {
  showAppToast(ScaffoldMessenger.maybeOf(context), message);
}

void showAppToast(ScaffoldMessengerState? messenger, String message) {
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        width: MediaQuery.sizeOf(messenger.context).width >= 480 ? 420 : null,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 3),
      ),
    );
}

Future<bool> confirmAction(
  BuildContext context,
  String question,
  String action,
) async =>
    await showGeneralDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss confirmation',
      barrierColor: AppColors.charcoal.withValues(alpha: .32),
      transitionDuration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 180),
      pageBuilder: (context, _, _) {
        final theme = Theme.of(context);
        return SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 16, 12, 0),
              child: Material(
                color: theme.colorScheme.surface,
                elevation: 12,
                borderRadius: BorderRadius.circular(16),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 380),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            question,
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          alignment: WrapAlignment.end,
                          spacing: 8,
                          children: [
                            TextButton(
                              autofocus: true,
                              onPressed: () => Navigator.pop(context, false),
                              child: const Text('Cancel'),
                            ),
                            FilledButton(
                              onPressed: () => Navigator.pop(context, true),
                              style: action == 'Delete'
                                  ? FilledButton.styleFrom(
                                      backgroundColor: theme.colorScheme.error,
                                      foregroundColor:
                                          theme.colorScheme.onError,
                                    )
                                  : null,
                              child: Text(action),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
      transitionBuilder: (_, animation, _, child) {
        final motion = animation.drive(CurveTween(curve: Curves.easeOutCubic));
        return FadeTransition(
          opacity: motion,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, -.025),
              end: Offset.zero,
            ).animate(motion),
            child: child,
          ),
        );
      },
    ) ??
    false;
