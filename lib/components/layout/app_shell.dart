import 'package:flutter/material.dart';

import '../../core/constants/app_spacing.dart';
import '../../core/router/app_destination.dart';
import '../navbar/app_navbar.dart';
import '../navbar/mobile_navbar.dart';
import 'app_footer.dart';

class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.selected,
    required this.onSelected,
    required this.onThemeToggle,
    required this.child,
  });

  final AppDestination selected;
  final ValueChanged<AppDestination> onSelected;
  final VoidCallback onThemeToggle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final liveMap = selected == AppDestination.liveVehicles;
    final media = MediaQuery.of(context);
    final desktop = media.size.width >= desktopBreakpoint;
    final contentInsets = desktop
        ? media.padding.copyWith(top: media.padding.top + 78)
        : media.padding.copyWith(
            bottom: liveMap ? media.padding.bottom + 72 : 0,
          );

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Column(
            children: [
              Expanded(
                child: MediaQuery(
                  data: media.copyWith(padding: contentInsets),
                  child: child,
                ),
              ),
              if (!liveMap)
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: EdgeInsets.only(bottom: desktop ? 0 : 72),
                    child: const AppFooter(),
                  ),
                ),
            ],
          ),
          if (desktop)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                minimum: const EdgeInsets.fromLTRB(24, 18, 24, 0),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1240),
                    child: AppNavbar(
                      selected: selected,
                      onSelected: onSelected,
                      onThemeToggle: onThemeToggle,
                    ),
                  ),
                ),
              ),
            )
          else
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                top: false,
                minimum: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 540),
                    child: MobileNavbar(
                      selected: selected,
                      onSelected: onSelected,
                      onThemeToggle: onThemeToggle,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
