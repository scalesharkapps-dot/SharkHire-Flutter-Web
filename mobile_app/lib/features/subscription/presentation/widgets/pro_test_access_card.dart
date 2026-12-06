import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_config.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/feedback.dart';
import '../../../../shared/widgets/app_surface.dart';
import '../../../authentication/presentation/providers/session_provider.dart';
import '../../data/pro_test_access_repository.dart';
import '../providers/application_links.dart';
import '../providers/pro_access.dart';
import '../providers/subscription_providers.dart';

/// The account's Pro testing access, or null when unknown.
final proTestAccessProvider = FutureProvider.autoDispose<ProTestAccess?>((
  ref,
) async {
  final subscriber = ref.watch(sessionProvider.select(subscriberOf));
  if (subscriber == null || !ApiConfig.isConfigured) return null;
  try {
    return await ref.read(proTestAccessRepositoryProvider).status();
  } catch (_) {
    return null;
  }
});

/// Plain words for the backend's answer to a test key.
String proTestKeyError(Object e) {
  final code = e is ApiException ? e.code?.toUpperCase() : null;
  return switch (code) {
    'PRO_TEST_ACCESS_DISABLED' =>
      'Pro testing is switched off on the server right now. Ask the '
          'backend team to turn it on.',
    'INVALID_PRO_TEST_KEY' => 'That key isn\'t right. Check it and try again.',
    'PRO_TEST_ACCESS_REVOKED' =>
      'An admin has turned off test access for this account.',
    'PRO_TEST_ACCESS_NOT_CONFIGURED' =>
      'Pro testing isn\'t set up on the server yet.',
    _ when e is RateLimitedException =>
      'Too many tries. Wait 15 minutes and try again.',
    _ when e is ApiException => e.message,
    _ => 'We couldn\'t reach SharkHire. Check your connection and try again.',
  };
}

/// "Pro test access": a tester types the key from the SharkHire team to
/// unlock Pro without payment. The key goes to the backend once, which
/// checks it; the app never stores it, and Pro shows only after the
/// backend confirms it.
class ProTestAccessCard extends ConsumerStatefulWidget {
  const ProTestAccessCard({super.key});

  @override
  ConsumerState<ProTestAccessCard> createState() => _ProTestAccessCardState();
}

class _ProTestAccessCardState extends ConsumerState<ProTestAccessCard> {
  final _key = TextEditingController();
  bool _busy = false;
  bool _show = false;
  String? _error;

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  void _refreshPro() {
    ref.invalidate(proDetailsProvider);
    ref.invalidate(applicationLinkUsageProvider);
    ref.invalidate(proTestAccessProvider);
    ref.invalidate(proDeniedProvider);
  }

  Future<void> _activate() async {
    final key = _key.text.trim();
    if (key.isEmpty) {
      setState(() => _error = 'Enter the key from the SharkHire team.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(proTestAccessRepositoryProvider).activate(key);
      _key.clear();
      _refreshPro();
      if (mounted) AppFeedback.show(context, 'Pro test access is on');
    } catch (e) {
      if (mounted) setState(() => _error = proTestKeyError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _turnOff() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(proTestAccessRepositoryProvider).turnOff();
      _refreshPro();
      if (mounted) AppFeedback.show(context, 'Pro test access is off');
    } catch (e) {
      if (mounted) setState(() => _error = proTestKeyError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall?.copyWith(color: AppColors.textSecondary);
    final access = ref.watch(proTestAccessProvider).value;
    final active = access?.active ?? false;
    final until = access?.expiresAt;

    return AppSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.key_outlined,
                size: 18,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text('Pro test access', style: text.titleSmall)),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          if (active) ...[
            Text(
              until == null
                  ? 'On for this account until it is turned off.'
                  : 'On for this account until '
                        '${MaterialLocalizations.of(context).formatMediumDate(until)}.',
              style: muted,
            ),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton(
              onPressed: _busy ? null : _turnOff,
              child: Text(_busy ? 'Turning off' : 'Turn off test access'),
            ),
          ] else ...[
            Text(
              'For testers. Enter the key from the SharkHire team to use Pro '
              'without payment.',
              style: muted,
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _key,
              enabled: !_busy,
              obscureText: !_show,
              autocorrect: false,
              enableSuggestions: false,
              autofillHints: const [],
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _activate(),
              decoration: InputDecoration(
                labelText: 'Test key',
                errorText: _error,
                errorMaxLines: 3,
                suffixIcon: IconButton(
                  tooltip: _show ? 'Hide key' : 'Show key',
                  onPressed: () => setState(() => _show = !_show),
                  icon: Icon(
                    _show
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton(
              onPressed: _busy ? null : _activate,
              child: Text(_busy ? 'Checking the key' : 'Activate Pro'),
            ),
          ],
          if (active && _error != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(_error!, style: muted?.copyWith(color: AppColors.error)),
          ],
        ],
      ),
    );
  }
}
