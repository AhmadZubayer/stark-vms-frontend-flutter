import 'dart:math' as math;

import 'package:flutter/material.dart';

class FleetMenu<T> extends StatelessWidget {
  const FleetMenu({
    super.key,
    required this.label,
    required this.options,
    required this.onSelected,
    required this.child,
    this.selected,
    this.matchWidth = false,
  });

  final String label;
  final Map<T, String> options;
  final ValueChanged<T>? onSelected;
  final Widget child;
  final T? selected;
  final bool matchWidth;

  Future<void> _open(BuildContext context) async {
    final navigator = Navigator.of(context);
    final overlay = navigator.overlay!.context.findRenderObject()! as RenderBox;
    final box = context.findRenderObject()! as RenderBox;
    final origin = box.localToGlobal(Offset.zero, ancestor: overlay);
    final viewport = overlay.size;
    final width = math.min(
      viewport.width - 24,
      matchWidth ? box.size.width : 208.0,
    );
    final height = math.min(320.0, options.length * 44.0 + 12);
    final below = viewport.height - origin.dy - box.size.height - 18;
    final above = origin.dy - 18;
    final opensUp = below < height && above > below;
    final menuHeight = math.min(
      height,
      math.max(48.0, opensUp ? above : below),
    );
    final left = (matchWidth ? origin.dx : origin.dx + box.size.width - width)
        .clamp(12.0, viewport.width - width - 12);
    final top = opensUp
        ? origin.dy - menuHeight - 6
        : origin.dy + box.size.height + 6;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final result = await showGeneralDialog<T>(
      context: context,
      useRootNavigator: false,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierDismissible: true,
      barrierColor: Colors.transparent,
      transitionDuration: reducedMotion
          ? Duration.zero
          : const Duration(milliseconds: 190),
      pageBuilder: (context, _, _) {
        final theme = Theme.of(context);
        final colors = theme.colorScheme;
        return Stack(
          children: [
            Positioned(
              left: left,
              top: top,
              width: width,
              height: menuHeight,
              child: Material(
                color: colors.surface,
                elevation: 12,
                shadowColor: colors.shadow.withValues(alpha: .24),
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: colors.onSurface.withValues(alpha: .12),
                  ),
                ),
                child: ListView(
                  padding: const EdgeInsets.all(6),
                  children: [
                    for (final option in options.entries)
                      Semantics(
                        selected: option.key == selected,
                        child: TextButton(
                          autofocus:
                              option.key == (selected ?? options.keys.first),
                          onPressed: () => Navigator.pop(context, option.key),
                          style: TextButton.styleFrom(
                            alignment: Alignment.centerLeft,
                            minimumSize: const Size.fromHeight(44),
                            foregroundColor: colors.onSurface,
                            backgroundColor: option.key == selected
                                ? colors.primary.withValues(alpha: .15)
                                : null,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  option.value,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (option.key == selected)
                                Icon(
                                  Icons.check_rounded,
                                  color: colors.primary,
                                  size: 16,
                                ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
      transitionBuilder: (_, animation, _, page) {
        final eased = animation.drive(CurveTween(curve: Curves.easeOutCubic));
        return FadeTransition(
          opacity: eased,
          child: SlideTransition(
            position: Tween(
              begin: Offset(0, opensUp ? .015 : -.015),
              end: Offset.zero,
            ).animate(eased),
            child: page,
          ),
        );
      },
    );
    if (context.mounted && result != null) onSelected?.call(result);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = onSelected != null && options.isNotEmpty;
    return Tooltip(
      message: label,
      child: Semantics(
        label: label,
        child: TextButton(
          onPressed: enabled ? () => _open(context) : null,
          style: TextButton.styleFrom(
            padding: EdgeInsets.zero,
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: child,
        ),
      ),
    );
  }
}

class FleetSelect extends StatelessWidget {
  const FleetSelect({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.label,
    this.validator,
  });

  final Map<String, String> options;
  final String? value;
  final ValueChanged<String>? onChanged;
  final String? label;
  final FormFieldValidator<String>? validator;

  @override
  Widget build(BuildContext context) => FormField<String>(
    initialValue: value,
    validator: validator,
    builder: (field) => FleetMenu<String>(
      label: label ?? 'Select option',
      options: options,
      selected: value,
      matchWidth: true,
      onSelected: onChanged == null
          ? null
          : (value) {
              field.didChange(value);
              onChanged!(value);
            },
      child: InputDecorator(
        isEmpty: false,
        decoration: InputDecoration(
          labelText: label,
          enabled: onChanged != null,
          errorText: field.errorText,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                options[value] ?? 'Select',
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.keyboard_arrow_down_rounded, size: 17),
          ],
        ),
      ),
    ),
  );
}
