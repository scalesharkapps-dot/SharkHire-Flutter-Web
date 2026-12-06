import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sharkhire/core/network/api_client.dart';
import 'package:sharkhire/core/network/auth_token_provider.dart';
import 'package:sharkhire/core/network/http_api_client.dart';
import 'package:sharkhire/core/network/api_exception.dart';
import 'package:sharkhire/features/job_search/data/repositories/api_jobs_repository.dart';
import 'package:sharkhire/features/subscription/data/pro_test_access_repository.dart';
import 'package:sharkhire/features/subscription/presentation/widgets/pro_test_access_card.dart';
import 'package:sharkhire/features/subscription/presentation/providers/application_links.dart';
import 'package:sharkhire/features/subscription/presentation/providers/pro_access.dart';
import 'package:sharkhire/features/subscription/presentation/providers/subscription_providers.dart';
import 'package:sharkhire/features/subscription/presentation/screens/pro_screen.dart';
import 'package:sharkhire/features/subscription/presentation/widgets/application_link_widgets.dart';

class _Token implements AuthTokenProvider {
  @override
  Future<String?> accessToken() async => 'test-token';
  @override
  Future<bool> refresh() async => false;
}

HttpApiClient _client(http.Response Function(http.Request) handler) =>
    HttpApiClient(
      baseUrl: 'https://api.example.test',
      tokens: _Token(),
      client: MockClient((r) async => handler(r)),
    );

http.Response _ok(Object data) =>
    http.Response(jsonEncode({'success': true, 'data': data}), 200);

/// Search API that answers page 1 with a cursor and page 2 without one.
class _PagedApi implements ApiClient {
  final queries = <Map<String, Object?>>[];

  @override
  Future<Object?> get(String path, {Map<String, Object?>? query}) async {
    queries.add(query ?? const {});
    final second = query?['cursor'] == 'c2';
    return {
      'items': [
        {
          'job_id': second ? 'w2' : 'w1',
          'job_title': second ? 'Data engineer' : 'Product designer',
          'employer_name': second ? 'Nordlys' : 'Atlas',
          'job_city': second ? 'Oslo' : 'Dubai',
          'job_country': second ? 'NO' : 'AE',
          'job_is_remote': false,
        },
      ],
      'pagination': {'has_more': !second, 'next_cursor': second ? null : 'c2'},
    };
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('Pro status from the backend', () {
    test('reads is_pro, the source and the period end', () {
      final s = ProStatus.fromJson({
        'is_pro': true,
        'pro_source': 'test_access',
        'access_status': 'pro_test_access',
        'current_period_end': '2026-12-31T00:00:00Z',
        'will_renew': false,
      });
      expect(s.isPro, isTrue);
      expect(s.source, ProSource.testAccess);
      expect(s.currentPeriodEnd, isNotNull);
      expect(s.subscriptionEnded, isFalse);
    });

    test('an expired subscription is Free and marked as ended', () {
      final s = ProStatus.fromJson({
        'is_pro': false,
        'access_status': 'subscription_expired',
      });
      expect(s.isPro, isFalse);
      expect(s.subscriptionEnded, isTrue);
    });

    ProviderContainer container(ProStatus? status) {
      final c = ProviderContainer(
        overrides: [
          subscriptionsEnabledProvider.overrideWithValue(false),
          proDetailsProvider.overrideWith((_) async => status),
        ],
      );
      addTearDown(c.dispose);
      return c;
    }

    test('Free from the backend locks Pro features', () async {
      final c = container(const ProStatus(isPro: false));
      await c.read(proStatusProvider.future);
      expect(c.read(proAccessProvider), isFalse);
    });

    test('Pro from the backend unlocks them', () async {
      final c = container(
        const ProStatus(isPro: true, source: ProSource.subscription),
      );
      await c.read(proStatusProvider.future);
      expect(c.read(proAccessProvider), isTrue);
    });

    test('a backend refusal locks them even if Pro was reported', () async {
      final c = container(const ProStatus(isPro: true));
      await c.read(proStatusProvider.future);
      c.read(proDeniedProvider.notifier).deny();
      expect(c.read(proAccessProvider), isFalse);
    });
  });

  group('Worldwide search pages', () {
    test('the next page is asked for with the cursor', () async {
      final api = _PagedApi();
      final repo = ApiJobsRepository(api);

      final first = await repo.searchPage('designer');
      expect(first.jobs.single.title, 'Product designer');
      expect(first.nextCursor, 'c2');
      expect(api.queries.last.containsKey('cursor'), isFalse);

      final second = await repo.searchPage('designer', cursor: 'c2');
      expect(api.queries.last['cursor'], 'c2');
      expect(second.jobs.single.title, 'Data engineer');
      expect(second.nextCursor, isNull);
    });
  });

  group('Application links', () {
    test('usage: Free has a daily allowance, Pro is unlimited', () {
      final free = ApplicationLinkUsage.fromJson({
        'plan': 'free',
        'unlimited': false,
        'limit': 5,
        'used': 2,
        'remaining': 3,
        'reset_at': '2026-12-07T09:00:00Z',
      });
      expect(free.isUsedUp, isFalse);
      expect(free.remaining, 3);
      expect(free.resetAt, isNotNull);

      final pro = ApplicationLinkUsage.fromJson({
        'plan': 'pro',
        'unlimited': true,
        'used': 40,
      });
      expect(pro.unlimited, isTrue);
      expect(pro.isUsedUp, isFalse);
    });

    test('the link comes from POST /jobs/{id}/apply-link', () async {
      late http.Request sent;
      final repo = ApiApplicationLinksRepository(
        _client((r) {
          sent = r;
          return _ok({
            'job_id': 'j1',
            'apply_url': 'https://employer.example/apply',
            'already_opened': false,
            'usage': {
              'plan': 'free',
              'unlimited': false,
              'limit': 5,
              'used': 1,
              'remaining': 4,
            },
          });
        }),
      );
      final link = await repo.open('j1');
      expect(sent.method, 'POST');
      expect(sent.url.path, '/api/v1/jobs/j1/apply-link');
      expect(link.applyUrl, 'https://employer.example/apply');
      expect(link.usage?.remaining, 4);
    });

    test('429 DAILY_APPLICATION_LIMIT_REACHED carries the usage', () async {
      final repo = ApiApplicationLinksRepository(
        _client(
          (_) => http.Response(
            jsonEncode({
              'success': false,
              'message': 'You have used today\'s 5 application links.',
              'error': {
                'code': 'DAILY_APPLICATION_LIMIT_REACHED',
                'message': 'You have used today\'s 5 application links.',
              },
              'data': {
                'limit': 5,
                'used': 5,
                'remaining': 0,
                'reset_at': '2026-12-07T09:00:00Z',
                'upgrade_available': true,
              },
            }),
            429,
          ),
        ),
      );
      Object? error;
      try {
        await repo.open('j1');
      } catch (e) {
        error = e;
      }
      expect(error, isA<DailyApplicationLimitReached>());
      final limit = error! as DailyApplicationLimitReached;
      expect(limit.message, contains('5 application links'));
      expect(limit.usage.limit, 5);
      expect(limit.usage.isUsedUp, isTrue);
      expect(limit.usage.resetAt, isNotNull);
    });

    testWidgets('usage line counts what is left today', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: LinkUsageLine(
              usage: ApplicationLinkUsage(
                plan: 'free',
                unlimited: false,
                limit: 5,
                used: 2,
                remaining: 3,
              ),
            ),
          ),
        ),
      );
      expect(find.textContaining('3 of 5', findRichText: true), findsOneWidget);
      expect(
        find.textContaining('application links left today', findRichText: true),
        findsOneWidget,
      );
    });
  });

  group('Pro test access', () {
    test('the key is sent once to /pro-test-access/activate', () async {
      late http.Request sent;
      final repo = ProTestAccessRepository(
        _client((r) {
          sent = r;
          return _ok({
            'access_type': 'pro_test',
            'test_access_enabled': true,
            'active': true,
            'expires_at': '2027-01-05T00:00:00Z',
          });
        }),
      );
      final access = await repo.activate('tester-key');
      expect(sent.method, 'POST');
      expect(sent.url.path, '/api/v1/pro-test-access/activate');
      expect(jsonDecode(sent.body), {'test_key': 'tester-key'});
      expect(access?.active, isTrue);
      expect(access?.expiresAt, isNotNull);
    });

    for (final (code, status, words) in [
      ('PRO_TEST_ACCESS_DISABLED', 403, 'switched off on the server'),
      ('INVALID_PRO_TEST_KEY', 403, "key isn't right"),
      ('PRO_TEST_ACCESS_REVOKED', 403, 'admin'),
      ('pro_test_access_not_configured', 503, "isn't set up"),
    ]) {
      test('$code is explained in plain words', () async {
        final repo = ProTestAccessRepository(
          _client(
            (_) => http.Response(
              jsonEncode({
                'success': false,
                'message': 'x',
                'error': {'code': code, 'message': 'x'},
              }),
              status,
            ),
          ),
        );
        Object? error;
        try {
          await repo.activate('k');
        } catch (e) {
          error = e;
        }
        expect(error, isA<ApiException>());
        expect(proTestKeyError(error!), contains(words));
      });
    }
  });

  group('Pro screen', () {
    testWidgets('shows benefits, Free vs Pro, and no fake purchase', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [subscriptionsEnabledProvider.overrideWithValue(false)],
          child: const MaterialApp(home: ProScreen()),
        ),
      );
      await tester.pump();
      expect(find.text('What Pro adds'), findsOneWidget);
      expect(find.text('Remote jobs'), findsWidgets);
      expect(find.text('Unlimited application links'), findsOneWidget);
      expect(find.text('5 a day'), findsOneWidget);
      // Payments are off: the button says so and does nothing.
      final upgrade = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Upgrade available soon'),
      );
      expect(upgrade.onPressed, isNull);
    });
  });
}
