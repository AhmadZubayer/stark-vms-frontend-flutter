import 'package:flutter/material.dart';

import '../../core/constants/app_spacing.dart';
import '../../theme/app_theme.dart';

Future<T?> showEditorPanel<T>(BuildContext context, WidgetBuilder builder) {
  final reduceMotion = MediaQuery.disableAnimationsOf(context);
  return showGeneralDialog<T>(
    context: context,
    useRootNavigator: true,
    barrierColor: AppColors.charcoal.withValues(alpha: 0.55),
    transitionDuration: reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 290),
    pageBuilder: (context, _, _) {
      final desktop = MediaQuery.sizeOf(context).width >= desktopBreakpoint;
      return Padding(
        padding: EdgeInsets.only(
          top: desktop ? 14 : 0,
          right: desktop ? 14 : 0,
          bottom: MediaQuery.viewInsetsOf(context).bottom + (desktop ? 14 : 0),
        ),
        child: LayoutBuilder(
          builder: (context, viewport) {
            return Align(
              alignment: desktop
                  ? Alignment.centerRight
                  : Alignment.bottomCenter,
              child: SizedBox(
                key: const ValueKey('editor-panel'),
                width: viewport.maxWidth * (desktop ? 0.45 : 1),
                height: viewport.maxHeight * (desktop ? 1 : 0.9),
                child: Material(
                  color: Theme.of(context).colorScheme.surface,
                  clipBehavior: Clip.antiAlias,
                  borderRadius: desktop
                      ? BorderRadius.circular(20)
                      : const BorderRadius.vertical(top: Radius.circular(16)),
                  child: SafeArea(child: Builder(builder: builder)),
                ),
              ),
            );
          },
        ),
      );
    },
    transitionBuilder: (context, animation, _, page) {
      final desktop = MediaQuery.sizeOf(context).width >= desktopBreakpoint;
      return SlideTransition(
        position: animation.drive(
          Tween(
            begin: desktop ? const Offset(1, 0) : const Offset(0, 1),
            end: Offset.zero,
          ).chain(CurveTween(curve: Curves.easeOutCubic)),
        ),
        child: page,
      );
    },
  );
}

class EditorPanel extends StatelessWidget {
  const EditorPanel({
    super.key,
    required this.title,
    required this.child,
    this.actions = const [],
    this.canClose = true,
    this.subtitle,
    this.status,
    this.tabs,
  });

  final String title;
  final Widget child;
  final List<Widget> actions;
  final bool canClose;
  final String? subtitle;
  final Widget? status;
  final Widget? tabs;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final separator = Divider(
      height: 1,
      color: theme.colorScheme.onSurface.withValues(alpha: 0.13),
    );
    return PopScope(
      canPop: canClose,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(22, 16, 22, tabs == null ? 12 : 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 10,
                            runSpacing: 3,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Semantics(
                                header: true,
                                child: Text(
                                  title,
                                  style: theme.textTheme.headlineSmall,
                                ),
                              ),
                              ?status,
                            ],
                          ),
                          if (subtitle case final text? when text.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child: Text(
                                text,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurface.withValues(
                                    alpha: .72,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close panel',
                      iconSize: 21,
                      onPressed: canClose
                          ? () => Navigator.of(context).pop()
                          : null,
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                if (tabs case final tabBar?) ...[
                  const SizedBox(height: 12),
                  tabBar,
                ],
              ],
            ),
          ),
          separator,
          Expanded(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 20),
              child: child,
            ),
          ),
          if (actions.isNotEmpty) ...[
            separator,
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 9, 20, 9),
              child: Wrap(
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: actions,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class EditorPanelTabs<T> extends StatelessWidget {
  const EditorPanelTabs({
    super.key,
    required this.labels,
    required this.selected,
    required this.onSelected,
  });

  final Map<T, Widget> labels;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.brightness == Brightness.dark
        ? AppColors.corporateBlue
        : AppColors.deepBlue;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 180);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final entry in labels.entries)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Semantics(
                selected: entry.key == selected,
                child: AnimatedContainer(
                  duration: duration,
                  curve: Curves.easeOutCubic,
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        width: 2,
                        color: entry.key == selected
                            ? accent
                            : Colors.transparent,
                      ),
                    ),
                  ),
                  child: TextButton(
                    onPressed: () => onSelected(entry.key),
                    style: TextButton.styleFrom(
                      foregroundColor: entry.key == selected
                          ? accent
                          : theme.colorScheme.onSurface.withValues(alpha: .74),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 9,
                      ),
                    ),
                    child: entry.value,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
