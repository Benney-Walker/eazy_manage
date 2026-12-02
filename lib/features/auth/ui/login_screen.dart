import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/session/session.dart';
import '../../../core/notification/notifications.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';

/// The sign-in screen: a split card with a gradient brand hero on the left and
/// the login form on the right — a modernized take on the JavaFX auth layout.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _staffIdCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscure = true;
  bool _busy = false;
  String? _error;

  /// Set once the user tries to sign in; from then on the sign-out reason
  /// (AuthState.notice) is no longer shown.
  bool _attempted = false;

  @override
  void dispose() {
    _staffIdCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    // Enter in the password field still calls this while a sign-in is
    // running (the button is disabled, the field isn't); send only one.
    if (_busy) return;
    final staffId = _staffIdCtrl.text.trim();
    final password = _passwordCtrl.text;

    if (staffId.isEmpty || password.isEmpty) {
      setState(() => _error = 'Enter your Staff ID and password.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
      _attempted = true;
    });

    final err = await ref
        .read(authProvider.notifier)
        .login(staffId: staffId, password: password);

    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) {
      notify(ref, context,
          action: 'Sign in', message: err, isError: true, showSnackbar: false);
      setState(() => _error = err);
    }
    // On success the router redirect swaps us into the shell automatically.
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    // An error from this screen, else why the app signed the user out (the
    // backend's message, e.g. "Session expired. Login again").
    final banner =
        _error ?? (_attempted ? null : ref.watch(authProvider).notice);

    return Scaffold(
      backgroundColor: c.bg,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: ConstrainedBox(
            // No height cap: the card sizes to its content, so a long or
            // multi-line backend message in the banner can't overflow it.
            // The scroll view handles small windows.
            constraints: const BoxConstraints(maxWidth: 920),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: const BorderRadius.all(AppRadius.xlR),
                border: Border.all(color: c.border, width: AppStroke.hairline),
                boxShadow: [
                  BoxShadow(
                    color: c.shadow,
                    blurRadius: 32,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: const BorderRadius.all(AppRadius.xlR),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _brandPanel(c),
                      Expanded(child: _formPanel(c, banner)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---- Left: gradient brand hero -----------------------------------------
  Widget _brandPanel(AppColors c) {
    return Container(
      width: 380,
      padding: const EdgeInsets.all(AppSpacing.xxl),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          // ~160° gradient, matching the JavaFX login hero direction.
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c.brand700, c.brand800],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: const BorderRadius.all(AppRadius.lgR),
                ),
                alignment: Alignment.center,
                child: const Text(
                  'E',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            'EazyManage',
            style: AppTypography.display.copyWith(color: Colors.white),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'by Bynex Labs',
            style: AppTypography.body.copyWith(
              color: Colors.white.withValues(alpha: 0.75),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Smart school management — records, attendance, results and finance in one place.',
            style: AppTypography.body.copyWith(
              color: Colors.white.withValues(alpha: 0.85),
              height: 1.5,
            ),
          ),
          const Spacer(),
          _feature(c, 'Secure student records'),
          const SizedBox(height: AppSpacing.md),
          _feature(c, 'Attendance & results'),
          const SizedBox(height: AppSpacing.md),
          _feature(c, 'Finance & report generation'),
        ],
      ),
    );
  }

  Widget _feature(AppColors c, String label) {
    return Row(
      children: [
        Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(999),
          ),
          child: const Icon(Icons.check_rounded, size: 13, color: Colors.white),
        ),
        const SizedBox(width: AppSpacing.md),
        Text(
          label,
          style: AppTypography.body.copyWith(
            color: Colors.white.withValues(alpha: 0.92),
          ),
        ),
      ],
    );
  }

  // ---- Right: login form --------------------------------------------------
  /// [banner] is the message to show above the button (computed in build:
  /// this screen's error, else the backend's sign-out reason), or null.
  Widget _formPanel(AppColors c, String? banner) {
    return Container(
      color: c.surface,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xxl,
        vertical: AppSpacing.xxl,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Welcome back',
                  style: AppTypography.title.copyWith(color: c.textPrimary)),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Sign in to your account to continue.',
                style: AppTypography.body.copyWith(color: c.textSecondary),
              ),
              const SizedBox(height: AppSpacing.xl),

              AppTextField(
                label: 'Staff ID',
                // The backend issues staff IDs as ST + number (ST100100, …).
                hint: 'e.g. ST100100',
                controller: _staffIdCtrl,
                // Enter moves on to the password instead of signing in with
                // an empty one.
                onSubmitted: (_) => FocusScope.of(context).nextFocus(),
              ),
              const SizedBox(height: AppSpacing.lg),

              AppTextField(
                label: 'Password',
                hint: 'Enter your password',
                controller: _passwordCtrl,
                obscureText: _obscure,
                onSubmitted: (_) => _submit(),
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _obscure = !_obscure),
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_off_rounded
                        : Icons.visibility_rounded,
                    size: 18,
                    color: c.textMuted,
                  ),
                  splashRadius: 18,
                ),
              ),

              if (banner != null) ...[
                const SizedBox(height: AppSpacing.lg),
                _errorBanner(c, banner),
              ],

              const SizedBox(height: AppSpacing.xl),
              AppButton.primary(
                label: 'Sign in',
                expand: true,
                busy: _busy,
                onPressed: _submit,
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                            'Staff are added by your school\'s admin. '
                                'Please contact your administrator.'),
                      ),
                    ),
                    child: Text('Enroll staff',
                        style: AppTypography.button
                            .copyWith(color: c.textSecondary)),
                  ),
                  Text('·', style: TextStyle(color: c.textMuted)),
                  TextButton(
                    onPressed: _busy ? null : () => context.go('/auth/subscribe'),
                    child: Text('Register institution',
                        style: AppTypography.button.copyWith(color: c.brand)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _errorBanner(AppColors c, String message) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: c.dangerSubtle,
        borderRadius: const BorderRadius.all(AppRadius.mdR),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline_rounded, size: 16, color: c.danger),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: AppTypography.caption.copyWith(color: c.danger),
            ),
          ),
        ],
      ),
    );
  }
}