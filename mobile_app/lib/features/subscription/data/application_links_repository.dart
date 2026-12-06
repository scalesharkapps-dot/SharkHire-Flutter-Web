import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/http_api_client.dart';

/// Backend code for a Free user who has opened today's allowance of
/// external application links.
const dailyApplicationLimitCode = 'DAILY_APPLICATION_LIMIT_REACHED';

/// How many external application links the user may still open
/// (`GET /api/v1/jobs/application-usage`, and `usage` on every apply-link).
///
/// Free: a rolling daily allowance counted by the backend. Pro: unlimited.
@immutable
class ApplicationLinkUsage {
  const ApplicationLinkUsage({
    required this.plan,
    required this.unlimited,
    this.limit,
    this.used = 0,
    this.remaining,
    this.resetAt,
  });

  factory ApplicationLinkUsage.fromJson(Map<String, Object?> j) {
    final unlimited = j['unlimited'] == true;
    return ApplicationLinkUsage(
      plan: (j['plan'] as String?) ?? (unlimited ? 'pro' : 'free'),
      unlimited: unlimited,
      limit: (j['limit'] as num?)?.toInt(),
      used: (j['used'] as num?)?.toInt() ?? 0,
      remaining: (j['remaining'] as num?)?.toInt(),
      resetAt: DateTime.tryParse('${j['reset_at'] ?? ''}')?.toLocal(),
    );
  }

  final String plan;
  final bool unlimited;
  final int? limit;
  final int used;
  final int? remaining;

  /// When the oldest link of the current window stops counting.
  final DateTime? resetAt;

  bool get isUsedUp => !unlimited && remaining != null && remaining! <= 0;

  @override
  bool operator ==(Object other) =>
      other is ApplicationLinkUsage &&
      other.plan == plan &&
      other.unlimited == unlimited &&
      other.limit == limit &&
      other.used == used &&
      other.remaining == remaining &&
      other.resetAt == resetAt;

  @override
  int get hashCode =>
      Object.hash(plan, unlimited, limit, used, remaining, resetAt);
}

/// The employer's application link, released by the backend.
@immutable
class ApplicationLink {
  const ApplicationLink({
    required this.applyUrl,
    this.alreadyOpened = false,
    this.usage,
  });

  final String applyUrl;

  /// Re-opened within the window, so it didn't use another link.
  final bool alreadyOpened;
  final ApplicationLinkUsage? usage;
}

/// The backend refused a link because today's Free allowance is used
/// (429 [dailyApplicationLimitCode]).
class DailyApplicationLimitReached implements Exception {
  const DailyApplicationLimitReached(this.message, this.usage);

  final String message;
  final ApplicationLinkUsage usage;

  @override
  String toString() => 'DailyApplicationLimitReached: $message';
}

/// External application links, counted and released by the backend. The
/// app never decides on its own whether a link may open.
abstract interface class ApplicationLinksRepository {
  Future<ApplicationLinkUsage?> usage();

  /// Asks the backend for [jobId]'s application link. Throws
  /// [DailyApplicationLimitReached] when the Free allowance is used.
  Future<ApplicationLink> open(String jobId);
}

class ApiApplicationLinksRepository implements ApplicationLinksRepository {
  const ApiApplicationLinksRepository(this._api);

  final ApiClient _api;

  @override
  Future<ApplicationLinkUsage?> usage() async {
    final data = await _api.get(ApiEndpoints.applicationUsage);
    return data is Map<String, Object?>
        ? ApplicationLinkUsage.fromJson(data)
        : null;
  }

  @override
  Future<ApplicationLink> open(String jobId) async {
    final Object? data;
    try {
      data = await _api.post(ApiEndpoints.applyLink(jobId));
    } on RateLimitedException catch (e) {
      if (e.code?.toUpperCase() == dailyApplicationLimitCode) {
        throw DailyApplicationLimitReached(
          e.message,
          ApplicationLinkUsage.fromJson({
            'plan': 'free',
            'unlimited': false,
            'remaining': 0,
            ...?e.data,
          }),
        );
      }
      rethrow;
    }
    final map = data is Map<String, Object?> ? data : const <String, Object?>{};
    final url = map['apply_url'] as String?;
    if (url == null || url.isEmpty) {
      throw const NotFoundException(
        'This job doesn\'t have an application link right now.',
      );
    }
    final usage = map['usage'];
    return ApplicationLink(
      applyUrl: url,
      alreadyOpened: map['already_opened'] == true,
      usage: usage is Map<String, Object?>
          ? ApplicationLinkUsage.fromJson(usage)
          : null,
    );
  }
}

final applicationLinksRepositoryProvider = Provider<ApplicationLinksRepository>(
  (ref) => ApiApplicationLinksRepository(ref.watch(apiClientProvider)),
);
