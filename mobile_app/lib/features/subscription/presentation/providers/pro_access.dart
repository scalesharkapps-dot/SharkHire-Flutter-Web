import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_config.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/http_api_client.dart';
import '../../../authentication/presentation/providers/session_provider.dart';
import 'subscription_providers.dart';

/// Backend error code for a Pro-only feature used without Pro.
const proFeatureRequiredCode = 'PRO_FEATURE_REQUIRED';

/// The backend's own answer to "is this user Pro?"
/// (`GET /api/v1/subscriptions/status` → `is_pro`). One small request per
/// sign-in, made only when a Pro-only control is on screen. Null when
/// unknown (signed out, employer/admin, mock data, or the request failed).
final proStatusProvider = FutureProvider<bool?>((ref) async {
  final subscriber = ref.watch(sessionProvider.select(subscriberOf));
  if (subscriber == null || !ApiConfig.isConfigured) return null;
  try {
    final data =
        await ref.watch(apiClientProvider).get(ApiEndpoints.subscriptionStatus)
            as Map<String, Object?>?;
    final pro = data?['is_pro'];
    return pro is bool ? pro : null;
  } catch (_) {
    return null; // Unknown: the backend still has the final say.
  }
});

/// Set when the backend refuses a Pro-only feature (403
/// [proFeatureRequiredCode]), so the app stops offering it to this user
/// until they sign in again.
class ProDenied extends Notifier<bool> {
  @override
  bool build() {
    ref.watch(sessionProvider.select((s) => s.user?.email));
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
