import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../components/layout/app_shell.dart';
import '../../features/admin/admin_page.dart';
import '../../features/admin/profile_page.dart';
import '../../features/auth/login_page.dart';
import '../../features/auth/state/session.dart';
import '../../features/documents/documents_page.dart';
import '../../features/drivers/drivers_page.dart';
import '../../features/live_vehicles/live_vehicles_page.dart';
import '../../features/maintenance/maintenance_page.dart';
import '../../features/overview/overview_page.dart';
import '../../features/vehicles/vehicles_page.dart';
import '../../theme/theme_controller.dart';
import 'app_destination.dart';

GoRouter buildAppRouter(
  ThemeController themeController,
  AppSession session, {
  VoidCallback? onUnknownRoute,
}) {
  const pages = {
    AppDestination.overview: OverviewPage(),
    AppDestination.liveVehicles: LiveVehiclesPage(),
    AppDestination.vehicles: VehiclesPage(),
    AppDestination.drivers: DriversPage(),
    AppDestination.maintenance: MaintenancePage(),
    AppDestination.documents: DocumentsPage(),
    AppDestination.profile: ProfilePage(),
    AppDestination.admin: AdminPage(),
  };

  return GoRouter(
    refreshListenable: session,
    redirect: (context, state) {
      if (state.error != null) {
        onUnknownRoute?.call();
        return '/';
      }
      final signIn = state.uri.path == '/login';
      if (session.token == null && !signIn) {
        return Uri(
          path: '/login',
          queryParameters: {'next': state.uri.toString()},
        ).toString();
      }
      if (session.token != null && signIn) {
        final next = state.uri.queryParameters['next'];
        return next != null &&
                next.startsWith('/') &&
                !next.startsWith('//') &&
                !next.startsWith('/login')
            ? next
            : '/';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => LoginPage(
          onThemeToggle: () =>
              themeController.toggle(Theme.of(context).brightness),
        ),
      ),
      ShellRoute(
        builder: (context, state, child) => AppShell(
          selected: AppDestination.fromPath(state.uri.path),
          onSelected: (destination) => context.go(destination.path),
          onThemeToggle: () =>
              themeController.toggle(Theme.of(context).brightness),
          child: child,
        ),
        routes: [
          for (final entry in pages.entries)
            GoRoute(
              path: entry.key.path,
              pageBuilder: (context, state) {
                final key = ValueKey(state.uri.toString());
                final status = state.uri.queryParameters['status'];
                final page = switch (entry.key) {
                  AppDestination.documents => DocumentsPage(
                    key: key,
                    expiry: state.uri.queryParameters['expiry'],
                  ),
                  AppDestination.vehicles => VehiclesPage(
                    key: key,
                    status: status,
                  ),
                  AppDestination.maintenance => MaintenancePage(
                    key: key,
                    status: status,
                  ),
                  _ => entry.value,
                };
                if (MediaQuery.disableAnimationsOf(context)) {
                  return NoTransitionPage(key: state.pageKey, child: page);
                }
                return CustomTransitionPage(
                  key: state.pageKey,
                  child: page,
                  transitionDuration: const Duration(milliseconds: 260),
                  reverseTransitionDuration: const Duration(milliseconds: 200),
                  transitionsBuilder: (context, animation, _, child) {
                    final eased = animation.drive(
                      CurveTween(curve: Curves.easeOutCubic),
                    );
                    return FadeTransition(
                      opacity: eased,
                      child: SlideTransition(
                        position: eased.drive(
                          Tween(
                            begin: const Offset(0.014, 0),
                            end: Offset.zero,
                          ),
                        ),
                        child: child,
                      ),
                    );
                  },
                );
              },
            ),
        ],
      ),
    ],
  );
}
