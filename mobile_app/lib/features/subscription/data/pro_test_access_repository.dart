import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/http_api_client.dart';

/// The signed-in account's temporary Pro testing access
/// (`/api/v1/pro-test-access`). Testing access, not a subscription.
@immutable
class ProTestAccess {
  const ProTestAccess({
    required this.enabled,
    required this.active,
    this.expiresAt,
    this.revokedBy,
    this.reactivationBlocked = false,
  });

  factory ProTestAccess.fromJson(Map<String, Object?> j) => ProTestAccess(
    enabled: j['test_access_enabled'] == true,
    active: j['active'] == true,
    expiresAt: DateTime.tryParse('${j['expires_at'] ?? ''}')?.toLocal(),
    revokedBy: j['revoked_by'] as String?,
    reactivationBlocked: j['reactivation_blocked'] == true,
  );

  /// Server flag `PRO_TEST_ACCESS_ENABLED`.
  final bool enabled;

  /// Test access currently grants Pro features.
  final bool active;

  /// Null: until turned off or the server flag is switched off.
  final DateTime? expiresAt;

  /// `self` or `admin` when it was turned off.
  final String? revokedBy;
  final bool reactivationBlocked;
}

/// Activates and ends Pro testing access. The backend checks the key and
/// decides; the app keeps no copy of it.
class ProTestAccessRepository {
  const ProTestAccessRepository(this._api);

  final ApiClient _api;

  Future<ProTestAccess?> status() async {
    final data = await _api.get(ApiEndpoints.proTestAccess);
    return data is Map<String, Object?> ? ProTestAccess.fromJson(data) : null;
  }

  Future<ProTestAccess?> activate(String key) async {
    final data = await _api.post(
      ApiEndpoints.proTestAccessActivate,
      body: {'test_key': key},
    );
    return data is Map<String, Object?> ? ProTestAccess.fromJson(data) : null;
  }

  Future<ProTestAccess?> turnOff() async {
    final data = await _api.delete(ApiEndpoints.proTestAccess);
    return data is Map<String, Object?> ? ProTestAccess.fromJson(data) : null;
  }
}

final proTestAccessRepositoryProvider = Provider<ProTestAccessRepository>(
  (ref) => ProTestAccessRepository(ref.watch(apiClientProvider)),
);
