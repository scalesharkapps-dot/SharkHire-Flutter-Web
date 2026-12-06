import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_config.dart';
import '../../../authentication/presentation/providers/session_provider.dart';
import '../../data/application_links_repository.dart';
import 'pro_access.dart';
import 'subscription_providers.dart';

export '../../data/application_links_repository.dart';

/// Today's external application-link allowance from the backend, for the
/// signed-in job seeker. Null when unknown (signed out, mock data, or the
/// request failed): the backend still counts every link on its own.
///
/// Fetched again on sign-in, when the Pro status changes, and after each
/// link the user opens.
final applicationLinkUsageProvider =
    FutureProvider.autoDispose<ApplicationLinkUsage?>((ref) async {
      final subscriber = ref.watch(sessionProvider.select(subscriberOf));
      if (subscriber == null || !ApiConfig.isConfigured) return null;
      // A new Pro answer (upgrade, expiry) changes the allowance.
      ref.watch(proStatusProvider.select((s) => s.value));
      try {
        return await ref.read(applicationLinksRepositoryProvider).usage();
      } catch (_) {
        return null;
      }
    });
