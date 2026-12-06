import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_config.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/http_api_client.dart';
import '../../../authentication/presentation/providers/session_provider.dart';
import '../../domain/pro_status.dart';
import 'subscription_providers.dart';

export '../../domain/pro_status.dart';

/// Backend error code for a Pro-only feature used without Pro.
const proFeatureRequiredCode = 'PRO_FEATURE_REQUIRED';

/// The backend's Pro answer for the signed-in job seeker
/// (`GET /api/v1/subscriptions/status` → `is_pro`, `pro_source`, …).
///
/// Fetched again on every sign-in (it watches the session), when the app
/// returns to the foreground ([ProStatusRefresher]), after the backend
/// refuses a Pro feature, and on pull-to-refresh on the Pro screen. Null
/// when unknown: signed out, employer/admin, mock data, or the request
/// failed. The backend stays the source of truth either way: it enforces
/// every Pro rule on its own.
final proDetailsProvider = FutureProvider<ProStatus?>((ref) async {
  final subscriber = ref.watch(sessionProvider.select(subscriberOf));
  if (subscriber == null || !ApiConfig.isConfigured) return null;
  final data = await ref
      .watch(apiClientProvider)
      .get(ApiEndpoints.subscriptionStatus);
  return data is Map<String, Object?> ? ProStatus.fromJson(data) : null;
});

/// Just `is_pro` from [proDetailsProvider]: null when unknown.
final proStatusProvider = FutureProvider<bool?>((ref) async {
  try {
    return (await ref.watch(proDetailsProvider.future))?.isPro;
  } catch (_) {
    return null; // Unknown: the backend still has the final say.
  }
});

/// Set when the backend refuses a Pro-only feature (403
/// [proFeatureRequiredCode]), so the app stops offering it. Cleared by the
/// next fresh Pro status (sign-in, app resume, refresh).
class ProDenied extends Notifier<bool> {
  @override
  bool build() {
    ref.watch(sessionProvider.select((s) => s.user?.email));
    // A fresh answer from the backend replaces an earlier refusal.
    ref.listen(proDetailsProvider, (_, next) {
      if (!next.isLoading && next.value != null) state = false;
    });
    return false;
  }

  void deny() => state = true;
}

final proDeniedProvider = NotifierProvider<ProDenied, bool>(ProDenied.new);

/// Whether the signed-in user may use Pro-only features (e.g. Remote jobs).
///
/// * With paid access enforced (`SUBSCRIPTIONS_ENABLED=true`): the
///   backend-verified subscription status.
/// * Otherwise: the backend's `is_pro` ([proStatusProvider]), so a Free
///   user sees the Pro prompt straight away instead of a search that the
///   backend then refuses. While that answer is unknown the control stays
///   available; a refusal ([proDeniedProvider]) locks it.
final proAccessProvider = Provider<bool>((ref) {
  if (ref.watch(subscriptionsEnabledProvider)) {
    return ref.watch(subscriptionProvider).isPaid;
  }
  if (ref.watch(proDeniedProvider)) return false;
  return ref.watch(proStatusProvider).value ?? true;
});

/// Whether [error] is the backend refusing a Pro-only feature.
bool isProFeatureRequired(Object? error) =>
    error is ForbiddenException &&
    error.code?.toUpperCase() == proFeatureRequiredCode;

/// Records a Pro refusal from the backend: locks Pro-only controls and asks
/// the backend again for the user's status (it may have just expired).
void recordProRefusal(WidgetRef ref) {
  ref.read(proDeniedProvider.notifier).deny();
  ref.invalidate(proDetailsProvider);
}
