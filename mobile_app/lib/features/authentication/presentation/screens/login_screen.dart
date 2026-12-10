import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/feedback.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/form_fields.dart';
import '../../data/login_preferences.dart';
import '../../data/repositories/auth_repository.dart';
import '../providers/session_provider.dart';
import '../widgets/auth_moments.dart';
import '../widgets/auth_scaffold.dart';
import '../../../../shared/widgets/fade_in_up.dart';

/// The result the backend's email-confirmation link (`GET /auth/confirm`)
/// puts on `/login?email_verified=true|false&reason=…`, as a banner, or
/// null when the address has no such result.
({String message, BannerTone tone})? emailVerifiedNotice(
  Map<String, String> query,
) {
  final verified = query['email_verified'];
  if (verified == null) return null;
  if (verified == 'true') {
    return (
      message: 'Your email is verified. Please sign in.',
      tone: BannerTone.success,
    );
  }
  return switch (query['reason']) {
    'link_expired' => (
      message:
          'This link has expired or was already used. If you already '
          'verified, sign in. Otherwise sign in to request a new email.',
      tone: BannerTone.warning,
    ),
    'too_many_attempts' => (
      message:
          'Too many attempts. Please wait a few minutes, then sign in to '
          'request a new email.',
      tone: BannerTone.warning,
    ),
    _ => (
      message:
          "We couldn't verify your email. Sign in to request a new "
          'confirmation email.',
      tone: BannerTone.error,
    ),
  };
}

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _passwordFocus = FocusNode();

  /// Goes up on every failed attempt, to shake the password field.
  int _failures = 0;
  bool _loading = false;
  bool _rememberMe = true;
  String? _error;

  /// The email-confirmation result from the link, read once.
  ({String message, BannerTone tone})? _verifyNotice;
  bool _readLink = false;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_readLink) return;
    _readLink = true;
    // Under the app's router; outside it (tests, previews) there's no link.
    final uri = GoRouter.maybeOf(context)?.state.uri;
    if (uri == null) return;
    _verifyNotice = emailVerifiedNotice(uri.queryParameters);
    if (_verifyNotice == null) return;
    // Drop email_verified / reason from the address bar (keep `next`), so a
    // refresh or a shared link doesn't show the message again.
    final rest = {...uri.queryParameters}
      ..remove('email_verified')
      ..remove('reason');
    final clean = Uri(
      path: uri.path,
      queryParameters: rest.isEmpty ? null : rest,
    );
    SystemNavigator.routeInformationUpdated(uri: clean, replace: true);
  }

  /// Fills in the remembered email and the last "Remember me" choice.
  Future<void> _loadPreferences() async {
    final prefs = await ref.read(loginPreferencesStoreProvider).read();
    if (!mounted) return;
    setState(() {
      _rememberMe = prefs.rememberMe;
      if (_email.text.isEmpty && prefs.email != null) {
        _email.text = prefs.email!;
      }
    });
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final email = _email.text.trim();
    try {
      await ref
          .read(sessionProvider.notifier)
          .signIn(email, _password.text, rememberMe: _rememberMe);
      await ref
          .read(loginPreferencesStoreProvider)
          .write(LoginPreferences(rememberMe: _rememberMe, email: email));
      // Ask the phone / browser password manager to save the email and
      // password (only with "Remember me"). The app never stores them.
      TextInput.finishAutofillContext(shouldSave: _rememberMe);
      // The router redirects to the right place for this user.
    } on AuthFailure catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _failures++;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'We couldn\'t log you in. Check your connection and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _fillDemo(String email) {
    _email.text = email;
    _password.text = MockAuthRepository.demoPassword;
    setState(() => _error = null);
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Log in to SharkHire',
      leading: ShyShark(passwordFocus: _passwordFocus),
      subtitle: 'Log in to see your matches and applications.',
      footer: AuthFooterLink(
        prompt: 'New to SharkHire?',
        action: 'Create account',
        onTap: () => context.pushReplacement(AppRoutes.register),
      ),
      children: [
        Form(
          key: _form,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_verifyNotice != null && _error == null) ...[
                  Semantics(
                    liveRegion: true,
                    child: InlineBanner(
                      message: _verifyNotice!.message,
                      tone: _verifyNotice!.tone,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
                if (_error != null) ...[
                  FadeInUp(
                    key: ValueKey(_failures),
                    child: InlineBanner(
                      message: _error!,
                      tone: BannerTone.error,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
                AppTextField(
                  label: 'Email',
                  sentenceCaseLabel: true,
                  controller: _email,
                  hint: 'name@example.com',
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  prefixIcon: Icons.mail_outline_rounded,
                  validator: Validators.email,
                ),
                const SizedBox(height: AppSpacing.lg),
                ShakeOnChange(
                  trigger: _failures,
                  child: PasswordField(
                    controller: _password,
                    focusNode: _passwordFocus,
                    sentenceCaseLabel: true,
                    validator: (v) =>
                        (v == null || v.isEmpty) ? 'Enter your password' : null,
                    onSubmitted: (_) => _submit(),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    Expanded(
                      child: _RememberMe(
                        value: _rememberMe,
                        onChanged: (v) => setState(() => _rememberMe = v),
                      ),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                        ),
                      ),
                      onPressed: () => context.push(AppRoutes.forgotPassword),
                      child: const Text('Forgot password?'),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                LoadingButton(
                  label: 'Log in',
                  loading: _loading,
                  onPressed: _submit,
                ),
                if (AppConfig.showGoogleSignIn) ...[
                  const SizedBox(height: AppSpacing.xl),
                  const LabeledDivider('or'),
                  const SizedBox(height: AppSpacing.xl),
                  OutlinedButton.icon(
                    onPressed: () => AppFeedback.show(
                      context,
                      'Google sign-in becomes available when SharkHire is connected to its account service.',
                    ),
                    icon: const _GoogleMark(),
                    label: const Text('Continue with Google'),
                  ),
                ],
                if (AppConfig.useMockData) ...[
                  const SizedBox(height: AppSpacing.xl),
                  _DemoAccounts(onPick: _fillDemo),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// "Remember me" checkbox with a tappable label.
class _RememberMe extends StatelessWidget {
  const _RememberMe({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: InkWell(
        onTap: () => onChanged(!value),
        borderRadius: AppRadius.mdAll,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox.square(
                dimension: 32,
                child: Checkbox(
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  value: value,
                  onChanged: (v) => onChanged(v ?? false),
                  activeColor: AppColors.ink,
                  checkColor: AppColors.onInk,
                  side: BorderSide(color: AppColors.borderStrong, width: 1.5),
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadius.smAll,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  'Remember me',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Neutral "G" mark (no third-party logo asset is bundled).
class _GoogleMark extends StatelessWidget {
  const _GoogleMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.borderStrong),
      ),
      child: const Text(
        'G',
        style: TextStyle(
          fontFamily: 'Archivo',
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
      ),
    );
  }
}

/// Development helper, shown only while the app runs on mock data.
class _DemoAccounts extends StatelessWidget {
  const _DemoAccounts({required this.onPick});

  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Demo accounts', style: text.titleSmall),
        const SizedBox(height: 2),
        Text(
          'Preview build only. Tap to fill the form.',
          style: text.bodySmall,
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            ActionChip(
              avatar: const Icon(Icons.person_outline_rounded, size: 18),
              label: const Text('Job seeker'),
              onPressed: () => onPick(MockAuthRepository.demoSeekerEmail),
            ),
            ActionChip(
              avatar: const Icon(Icons.business_center_outlined, size: 18),
              label: const Text('Employer'),
              onPressed: () => onPick(MockAuthRepository.demoEmployerEmail),
            ),
            ActionChip(
              avatar: const Icon(Icons.admin_panel_settings_outlined, size: 18),
              label: const Text('Admin'),
              onPressed: () => onPick(MockAuthRepository.demoAdminEmail),
            ),
          ],
        ),
      ],
    );
  }
}
