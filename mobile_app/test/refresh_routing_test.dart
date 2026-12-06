import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharkhire/core/routing/app_routes.dart';
import 'package:sharkhire/core/routing/route_guard.dart';
import 'package:sharkhire/features/authentication/domain/session.dart';
import 'package:sharkhire/features/subscription/presentation/providers/pro_access.dart';
import 'package:sharkhire/features/subscription/presentation/providers/subscription_providers.dart';

import 'helpers.dart';

void main() {
  group('Browser refresh on a protected page', () {
    test('waits on the splash until the saved sign-in is restored', () {
      expect(
        routeGuard(
          Session.signedOut,
          AppRoutes.applications,
          fullLocation: AppRoutes.applications,
          authReady: false,
        ),
        AppRoutes.splashWith(next: AppRoutes.applications),
      );
      // Nested pages keep their full path and query.
      expect(
        routeGuard(
          Session.signedOut,
          '/jobs/abc',
          fullLocation: '/jobs/abc?tab=2',
          authReady: false,
        ),
        AppRoutes.splashWith(next: '/jobs/abc?tab=2'),
      );
      // The splash itself is never redirected while waiting.
      expect(
        routeGuard(Session.signedOut, AppRoutes.splash, authReady: false),
        isNull,
      );
    });

    test('a restored session stays on the requested page', () {
      expect(
        routeGuard(
          seekerSession,
          AppRoutes.applications,
          fullLocation: AppRoutes.applications,
        ),
        isNull,
      );
      expect(
        routeGuard(seekerSession, '/jobs/abc', fullLocation: '/jobs/abc'),
        isNull,
      );
    });

    test('a real sign-out asks to log in, then returns to the page', () {
      final toLogin = routeGuard(
        Session.signedOut,
        AppRoutes.profile,
        fullLocation: AppRoutes.profile,
      );
      expect(toLogin, AppRoutes.loginWith(next: AppRoutes.profile));
      // After logging in on that URL, the guard continues to the page.
      expect(
        routeGuard(seekerSession, AppRoutes.login, fullLocation: toLogin),
        AppRoutes.profile,
      );
    });

    test('next never leaves the app or the user\'s role', () {
      expect(
        routeGuard(
          seekerSession,
          AppRoutes.login,
          fullLocation: '/login?next=https://evil.example',
        ),
        AppRoutes.home,
      );
      expect(
        routeGuard(
          seekerSession,
          AppRoutes.login,
          fullLocation: '/login?next=${AppRoutes.adminOverview}',
        ),
        AppRoutes.home,
      );
      expect(
        routeGuard(
          employerSession,
          AppRoutes.login,
          fullLocation: '/login?next=${AppRoutes.employerJobs}',
        ),
        AppRoutes.employerJobs,
      );
    });
  });

  group('Remote is Pro-only', () {
    ProviderContainer container({bool? isPro, bool denied = false}) {
      final c = ProviderContainer(
        overrides: [
          subscriptionsEnabledProvider.overrideWithValue(false),
          proStatusProvider.overrideWith((ref) async => isPro),
        ],
      );
      addTearDown(c.dispose);
      if (denied) c.read(proDeniedProvider.notifier).deny();
      return c;
    }

    test('a Free user (backend is_pro=false) is locked out', () async {
      final c = container(isPro: false);
      await c.read(proStatusProvider.future);
      expect(c.read(proAccessProvider), isFalse);
    });

    test('a Pro user keeps Remote', () async {
      final c = container(isPro: true);
      await c.read(proStatusProvider.future);
      expect(c.read(proAccessProvider), isTrue);
    });

    test(
      'a 403 PRO_FEATURE_REQUIRED locks Remote even if status is unknown',
      () async {
        final c = container(denied: true);
        await c.read(proStatusProvider.future);
        expect(c.read(proAccessProvider), isFalse);
      },
    );
  });
}
