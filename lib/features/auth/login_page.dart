import 'package:flutter/material.dart';

import '../../components/layout/app_footer.dart';
import '../../components/navbar/brand_wordmark.dart';
import '../../theme/app_theme.dart';
import '../../components/navbar/theme_toggle.dart';
import '../../core/network/fleet_scope.dart';
import 'data/auth_repository.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.onThemeToggle});

  final VoidCallback onThemeToggle;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _passwordVisible = false;
  String? _error;

  Future<void> _login() async {
    if (_busy || !_form.currentState!.validate()) return;
    final repository = AuthRepository(FleetScope.of(context));
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await repository.login(_email.text.trim(), _password.text);
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = '$error';
          _busy = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 850;
            return Padding(
              padding: EdgeInsets.all(wide ? 24 : 12),
              child: Material(
                color: theme.brightness == Brightness.dark
                    ? AppColors.darkMainBackground
                    : AppColors.softGray,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(21),
                  side: BorderSide(
                    color: theme.colorScheme.onSurface.withValues(alpha: .13),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(child: _buildFormPane(context)),
                    if (wide) const Expanded(child: _LoginVisualPane()),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildFormPane(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final theme = Theme.of(context);
      final horizontal = bounds.maxWidth >= 560 ? 48.0 : 22.0;
      return SingleChildScrollView(
        key: const ValueKey('login-form-pane'),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: bounds.maxHeight),
          child: Padding(
            padding: EdgeInsets.fromLTRB(horizontal, 20, horizontal, 13),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const BrandWordmark(fontSize: 21),
                    const Spacer(),
                    ThemeToggle(onToggle: widget.onThemeToggle),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 26),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 570),
                    child: Form(
                      key: _form,
                      child: AutofillGroup(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Welcome back',
                              style: Theme.of(context).textTheme.headlineMedium
                                  ?.copyWith(
                                    fontSize: bounds.maxWidth >= 520 ? 38 : 30,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -1,
                                  ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Sign in to manage your fleet and operations.',
                              style: Theme.of(context).textTheme.bodyLarge
                                  ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface
                                        .withValues(alpha: .72),
                                  ),
                            ),
                            const SizedBox(height: 32),
                            _fieldLabel(context, 'Work email'),
                            TextFormField(
                              controller: _email,
                              enabled: !_busy,
                              keyboardType: TextInputType.emailAddress,
                              autofillHints: const [AutofillHints.username],
                              textInputAction: TextInputAction.next,
                              decoration: _inputDecoration(
                                hint: 'name@company.com',
                                icon: Icons.mail_outline,
                              ),
                              validator: (value) =>
                                  value == null || value.trim().isEmpty
                                  ? 'Enter your email'
                                  : null,
                            ),
                            const SizedBox(height: 18),
                            _fieldLabel(context, 'Password'),
                            TextFormField(
                              controller: _password,
                              enabled: !_busy,
                              obscureText: !_passwordVisible,
                              autofillHints: const [AutofillHints.password],
                              textInputAction: TextInputAction.done,
                              decoration:
                                  _inputDecoration(
                                    icon: Icons.lock_outline,
                                  ).copyWith(
                                    suffixIcon: IconButton(
                                      iconSize: 18,
                                      visualDensity: VisualDensity.compact,
                                      tooltip: _passwordVisible
                                          ? 'Hide password'
                                          : 'Show password',
                                      onPressed: _busy
                                          ? null
                                          : () => setState(
                                              () => _passwordVisible =
                                                  !_passwordVisible,
                                            ),
                                      icon: Icon(
                                        _passwordVisible
                                            ? Icons.visibility_off_outlined
                                            : Icons.visibility_outlined,
                                      ),
                                    ),
                                  ),
                              validator: (value) =>
                                  value == null || value.isEmpty
                                  ? 'Enter your password'
                                  : null,
                              onFieldSubmitted: (_) => _login(),
                            ),
                            const SizedBox(height: 24),
                            if (_error case final error?) ...[
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.errorContainer,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.error_outline,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onErrorContainer,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        error,
                                        style: TextStyle(
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.onErrorContainer,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                            ],
                            SizedBox(
                              height: 54,
                              child: FilledButton(
                                onPressed: _busy ? null : _login,
                                style: FilledButton.styleFrom(
                                  shape: const StadiumBorder(),
                                ),
                                child: _busy
                                    ? const SizedBox(
                                        width: 21,
                                        height: 21,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Text('Sign in'),
                                          SizedBox(width: 8),
                                          Icon(Icons.arrow_forward_rounded),
                                        ],
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Column(
                  children: [
                    Text(
                      '© 2026 StarkVMS',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: .72,
                        ),
                      ),
                    ),
                    const AppFooter(),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );

  Widget _fieldLabel(BuildContext context, String label) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 5),
    child: Text(label, style: Theme.of(context).textTheme.labelLarge),
  );

  InputDecoration _inputDecoration({required IconData icon, String? hint}) {
    final colors = Theme.of(context).colorScheme;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(28),
      borderSide: BorderSide(color: colors.onSurface.withValues(alpha: .18)),
    );
    return InputDecoration(
      hintText: hint,
      fillColor: colors.surface,
      filled: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      enabledBorder: border,
      disabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: BorderSide(color: colors.primary, width: 2),
      ),
      errorBorder: border.copyWith(borderSide: BorderSide(color: colors.error)),
      focusedErrorBorder: border.copyWith(
        borderSide: BorderSide(color: colors.error, width: 2),
      ),
      prefixIcon: Icon(icon, size: 19),
      prefixIconConstraints: const BoxConstraints(minWidth: 45, minHeight: 45),
      suffixIconConstraints: const BoxConstraints(minWidth: 44, minHeight: 44),
    );
  }
}

class _LoginVisualPane extends StatelessWidget {
  const _LoginVisualPane();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    key: const ValueKey('login-visual-pane'),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          Color.lerp(AppColors.deepBlue, AppColors.corporateBlue, .22)!,
          AppColors.deepBlue,
          Color.lerp(AppColors.deepBlue, AppColors.darkMainBackground, .40)!,
        ],
      ),
    ),
    child: CustomPaint(
      painter: const _FleetRoutes(),
      child: Align(
        alignment: Alignment.topLeft,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(42, 48, 36, 0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 415),
            child: Text(
              'Every vehicle, driver and service in one place.',
              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                color: AppColors.white,
                height: 1.28,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _FleetRoutes extends CustomPainter {
  const _FleetRoutes();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final routes = [
      Path()
        ..moveTo(0, h * .53)
        ..cubicTo(w * .29, h * .46, w * .46, h * .58, w * .78, h * .28)
        ..quadraticBezierTo(w * .91, h * .16, w, h * .17),
      Path()
        ..moveTo(0, h * .79)
        ..cubicTo(w * .20, h * .72, w * .30, h * .83, w * .51, h * .62)
        ..cubicTo(w * .69, h * .43, w * .87, h * .47, w, h * .35),
    ];
    final line = Paint()
      ..color = AppColors.white.withValues(alpha: .25)
      ..strokeWidth = 2;
    for (final route in routes) {
      for (final metric in route.computeMetrics()) {
        for (
          double distance = 0;
          distance < metric.length - 5;
          distance += 12
        ) {
          final start = metric.getTangentForOffset(distance)!;
          final end = metric.getTangentForOffset(distance + 5)!;
          canvas.drawLine(start.position, end.position, line);
        }
      }
    }
    final pin = Offset(w * .51, h * .62);
    canvas.drawCircle(
      pin,
      17,
      Paint()..color = AppColors.corporateBlue.withValues(alpha: .22),
    );
    canvas.drawCircle(pin, 7, Paint()..color = AppColors.corporateBlue);
    for (final offset in [
      Offset(w * .60, h * .43),
      Offset(w * .83, h * .425),
      Offset(w * .24, h * .77),
    ]) {
      canvas.drawCircle(
        offset,
        5,
        Paint()..color = AppColors.white.withValues(alpha: .70),
      );
    }
  }

  @override
  bool shouldRepaint(_FleetRoutes oldDelegate) => false;
}
