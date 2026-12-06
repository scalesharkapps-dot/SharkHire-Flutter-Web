import 'package:flutter/foundation.dart';

/// Why the backend counts this account as Pro.
enum ProSource {
  /// A verified store subscription.
  subscription,

  /// A SharkHire staff role.
  staff,

  /// Temporary Pro test access granted by the backend.
  testAccess;

  static ProSource? parse(Object? v) => switch (v) {
    'subscription' => ProSource.subscription,
    'staff' => ProSource.staff,
    'test_access' => ProSource.testAccess,
    _ => null,
  };
}

/// The backend's answer to "is this user Pro?", from
/// `GET /api/v1/subscriptions/status`. The app never decides this itself.
@immutable
class ProStatus {
  const ProStatus({
    required this.isPro,
    this.source,
    this.accessStatus,
    this.subscriptionStatus,
    this.currentPeriodEnd,
    this.willRenew,
  });

  factory ProStatus.fromJson(Map<String, Object?> j) => ProStatus(
    isPro: j['is_pro'] == true,
    source: ProSource.parse(j['pro_source']),
    accessStatus: j['access_status'] as String?,
    subscriptionStatus: j['subscription_status'] as String?,
    currentPeriodEnd: DateTime.tryParse(
      j['current_period_end'] as String? ?? '',
    )?.toLocal(),
    willRenew: j['will_renew'] as bool?,
  );

  final bool isPro;
  final ProSource? source;

  /// e.g. `trial_active`, `subscription_active`, `subscription_expired`,
  /// `billing_issue`, `pro_test_access`, `payment_required`, `exempt`.
  final String? accessStatus;
  final String? subscriptionStatus;
  final DateTime? currentPeriodEnd;
  final bool? willRenew;

  /// A subscription that has run out or was cancelled and ended.
  bool get subscriptionEnded =>
      !isPro &&
      (accessStatus == 'subscription_expired' ||
          subscriptionStatus == 'expired' ||
          subscriptionStatus == 'cancelled');

  bool get hasBillingIssue => accessStatus == 'billing_issue';

  @override
  bool operator ==(Object other) =>
      other is ProStatus &&
      other.isPro == isPro &&
      other.source == source &&
      other.accessStatus == accessStatus &&
      other.subscriptionStatus == subscriptionStatus &&
      other.currentPeriodEnd == currentPeriodEnd &&
      other.willRenew == willRenew;

  @override
  int get hashCode => Object.hash(
    isPro,
    source,
    accessStatus,
    subscriptionStatus,
    currentPeriodEnd,
    willRenew,
  );
}
