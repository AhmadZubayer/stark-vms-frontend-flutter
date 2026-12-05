import 'package:flutter/material.dart';

import '../../core/router/app_destination.dart';
import '../../theme/app_theme.dart';
import 'nav_pill_item.dart';

class NavPillMenu extends StatelessWidget {
  const NavPillMenu({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final AppDestination selected;
  final ValueChanged<AppDestination> onSelected;

  @override
  Widget build(BuildContext context) {
    const destinations = AppDestination.desktop;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 300);
    final style = Theme.of(context).textTheme.labelLarge!.copyWith(
      fontSize: 15,
      fontWeight: FontWeight.w500,
      letterSpacing: -0.25,
    );
    final direction = Directionality.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    const horizontalPadding = 14.0;
    final widths = destinations.map((item) {
      final painter = TextPainter(
        text: TextSpan(text: item.label, style: style),
        textDirection: direction,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final width = painter.width.ceilToDouble() + horizontalPadding * 2;
      painter.dispose();
      return width;
    }).toList();
    final selectedIndex = destinations.indexOf(selected);
    final pillIndex = selectedIndex < 0 ? 0 : selectedIndex;
    const height = 34.0;

    return DecoratedBox(
      decoration: const ShapeDecoration(
        color: AppColors.deepBlue,
        shape: StadiumBorder(),
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: SizedBox(
          height: height,
          width: widths.reduce((total, width) => total + width),
          child: Stack(
            children: [
              AnimatedPositionedDirectional(
                key: const ValueKey('desktop-selection'),
                duration: duration,
                curve: Curves.easeInOutCubic,
                start: widths.take(pillIndex).fold<double>(0, (a, b) => a + b),
                width: widths[pillIndex],
                top: 0,
                bottom: 0,
                child: AnimatedOpacity(
                  opacity: selectedIndex < 0 ? 0 : 1,
                  duration: duration,
                  child: const DecoratedBox(
                    decoration: ShapeDecoration(
                      color: AppColors.softGray,
                      shape: StadiumBorder(),
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  for (var index = 0; index < destinations.length; index++)
                    SizedBox(
                      width: widths[index],
                      height: height,
                      child: NavPillItem(
                        label: destinations[index].label,
                        selected: index == selectedIndex,
                        style: style,
                        duration: duration,
                        onPressed: () => onSelected(destinations[index]),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
