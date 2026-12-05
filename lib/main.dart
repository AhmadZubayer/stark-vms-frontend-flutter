import 'package:flutter/material.dart';

import 'components/shared/record_card.dart';
import 'core/network/api_client.dart';
import 'core/network/fleet_scope.dart';
import 'core/router/app_router.dart';
import 'features/auth/state/session.dart';
import 'theme/app_theme.dart';
import 'theme/theme_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final session = await AppSession.load();
  runApp(
    MainApp(themeController: await ThemeController.load(), session: session),
  );
}

class MainApp extends StatefulWidget {
  const MainApp({
    super.key,
    required this.themeController,
    this.api,
    this.session,
  });

  final ApiClient? api;
  final AppSession? session;

  final ThemeController themeController;

  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {
  late final _api =
      widget.api ?? ApiClient(session: widget.session ?? AppSession());
  final _messenger = GlobalKey<ScaffoldMessengerState>();
  late final _router = buildAppRouter(
    widget.themeController,
    _api.session,
    onUnknownRoute: () {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          showAppToast(
            _messenger.currentState,
            'Route not found. Redirected to dashboard.',
          );
        }
      });
    },
  );

  @override
  void dispose() {
    _router.dispose();
    if (widget.api == null) {
      _api.close();
      _api.session.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: widget.themeController,
      builder: (context, mode, _) => FleetScope(
        api: _api,
        child: MaterialApp.router(
          title: 'StarkVMS V2',
          scaffoldMessengerKey: _messenger,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: mode,
          routerConfig: _router,
        ),
      ),
    );
  }
}
