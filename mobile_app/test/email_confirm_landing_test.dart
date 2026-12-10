// Backend PR 13: the confirmation link lands on
// /login?email_verified=true|false&reason=…, and signup / forgot-password
// send client_platform.

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sharkhire/core/network/auth_token_provider.dart';
import 'package:sharkhire/core/network/http_api_client.dart';
import 'package:sharkhire/features/authentication/data/repositories/api_auth_repository.dart';
import 'package:sharkhire/features/authentication/presentation/providers/auth_link_provider.dart';
import 'package:sharkhire/features/authentication/presentation/screens/login_screen.dart';
import 'package:sharkhire/shared/models/domain_enums.dart';
import 'package:sharkhire/shared/widgets/form_fields.dart';

import 'helpers.dart';

void main() {
  group('client_platform', () {
    test('web, android, ios; nothing on desktop', () {
      expect(
        clientPlatform(isWeb: true, platform: TargetPlatform.android),
        'web',
      );
      expect(
        clientPlatform(isWeb: false, platform: TargetPlatform.android),
        'android',
      );
      expect(clientPlatform(isWeb: false, platform: TargetPlatform.iOS), 'ios');
      expect(
        clientPlatform(isWeb: false, platform: TargetPlatform.windows),
        isNull,
      );
    });

    test('sent with signup and forgot-password', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final bodies = <String, Map<String, Object?>>{};
      final api = HttpApiClient(
        baseUrl: 'https://api.example.test',
        tokens: const NoTokenProvider(),
        client: MockClient((req) async {
          bodies[req.url.path] = jsonDecode(req.body) as Map<String, Object?>;
          return http.Response(
            '{"success":true,"message":"ok","data":{"user":{"full_name":"A"},'
            '"session":null},"error":null}',
            200,
          );
        }),
      );
      final repo = ApiAuthRepository(
        api,
        SessionTokenManager(store: MemoryTokenStore(), baseUrl: 'http://x'),
      );
      await repo.signUp(
        fullName: 'Sara Malik',
        email: 'sara@example.com',
        password: 'Secret123!',
        role: AppRole.jobSeeker,
      );
      await repo.sendPasswordReset('sara@example.com');
      expect(bodies['/api/v1/auth/signup']?['client_platform'], 'android');
      expect(
        bodies['/api/v1/auth/forgot-password']?['client_platform'],
        'android',
      );
    });
  });

  group('email_verified notice', () {
    test('maps each result to a message', () {
      expect(emailVerifiedNotice({}), isNull);
      expect(
        emailVerifiedNotice({'email_verified': 'true'})!.tone,
        BannerTone.success,
      );
      expect(
        emailVerifiedNotice({
          'email_verified': 'false',
          'reason': 'link_expired',
        })!.message,
        contains('expired'),
      );
      expect(
        emailVerifiedNotice({
          'email_verified': 'false',
          'reason': 'server_error',
        })!.tone,
        BannerTone.error,
      );
    });

    Future<void> openLogin(WidgetTester tester, String location) async {
      usePhone(tester);
      await launchApp(tester);
      await tester.pumpAndSettle();
      GoRouter.of(tester.element(find.byType(Navigator).first)).go(location);
      await tester.pumpAndSettle();
    }

    testWidgets('login shows the verified message', (tester) async {
      await openLogin(tester, '/login?email_verified=true');
      expect(find.text('Log in to SharkHire'), findsOneWidget);
      expect(
        find.text('Your email is verified. Please sign in.'),
        findsOneWidget,
      );
    });

    testWidgets('login shows the expired-link message', (tester) async {
      await openLogin(
        tester,
        '/login?email_verified=false&reason=link_expired',
      );
      expect(find.textContaining('This link has expired'), findsOneWidget);
    });

    testWidgets('plain login shows no notice', (tester) async {
      await openLogin(tester, '/login');
      expect(find.textContaining('verified'), findsNothing);
    });
  });

  testWidgets(
    'web: the link opens the page at /login?email_verified=… (hash routing)',
    (tester) async {
      usePhone(tester);
      await launchApp(
        tester,
        overrides: [
          emailVerifiedLandingProvider.overrideWith(
            () => EmailVerifiedLanding()
              ..browserUrl = () => Uri.parse(
                'https://sharkhire.vercel.app/login?email_verified=true#/',
              ),
          ),
        ],
      );
      await tester.pumpAndSettle();
      expect(find.text('Log in to SharkHire'), findsOneWidget);
      expect(
        find.text('Your email is verified. Please sign in.'),
        findsOneWidget,
      );
    },
  );
}
