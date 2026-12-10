import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/auth_link.dart';

/// Holds the email link (confirmation or password recovery) that opened the
/// app until its screen picks it up.
///
/// Links arrive through the router: on Android and iOS Flutter hands the
/// deep link to GoRouter whether the app was closed, in the background or
/// running; on the web the page itself was opened at the link. [capture]
/// stores the link and returns a clean in-app path, so tokens never stay in
/// the address bar, the route history or logs.
class AuthLinkController extends Notifier<AuthLink?> {
  bool _checkedBrowserUrl = false;
  String? _lastFingerprint;

  @override
  AuthLink? build() => null;

  /// The URL the web page was loaded with. Overridable in tests.
  @visibleForTesting
  Uri Function()? browserUrl;

  /// Called from the router's redirect for every navigation. Returns the
  /// path to show the link's screen, or null when [location] isn't a link.
  String? capture(Uri location) {
    // The clean in-app screens themselves are not links.
    final isCleanScreen =
        (location.path == AuthLink.callbackPath ||
            location.path == AuthLink.resetPasswordPath) &&
        !location.hasQuery &&
        location.fragment.isEmpty;
    var link = isCleanScreen ? null : AuthLink.fromUri(location);
    if (link == null && !_checkedBrowserUrl && (kIsWeb || browserUrl != null)) {
      // Web: the app uses hash routing, so the link's path, query and
      // fragment are only in the page URL, not in the route. It may also
      // be the home page (Supabase's Site URL fallback).
      _checkedBrowserUrl = true;
      link = AuthLink.fromUri((browserUrl ?? () => Uri.base)());
    }
    if (link == null) return null;
    // The same link delivered twice (e.g. resume + cold start) is handled
    // once; the screen keeps its own state.
    if (link.fingerprint != _lastFingerprint) {
      _lastFingerprint = link.fingerprint;
      state = link;
    }
    return link.kind == AuthLinkKind.recovery
        ? AuthLink.resetPasswordPath
        : AuthLink.callbackPath;
  }

  /// Hands the link to its screen and forgets it, so tokens don't linger.
  AuthLink? take() {
    final link = state;
    state = null;
    return link;
  }
}

final authLinkProvider = NotifierProvider<AuthLinkController, AuthLink?>(
  AuthLinkController.new,
);

/// The result of the backend's confirmation link (`GET /auth/confirm`),
/// which lands on `/login?email_verified=true|false&reason=…`.
///
/// On the web the app uses hash routing, so that query is only in the page
/// URL, not in the route: [capture] reads it once, keeps it for the login
/// screen and sends the user there.
class EmailVerifiedLanding extends Notifier<Map<String, String>?> {
  bool _checkedBrowserUrl = false;

  /// Kept in a field, not in `state`: it is read during routing and build,
  /// where changing a provider is not allowed, and nothing listens to it.
  Map<String, String>? _result;

  @override
  Map<String, String>? build() => null;

  /// The URL the web page was loaded with. Overridable in tests.
  @visibleForTesting
  Uri Function()? browserUrl;

  /// Called from the router's redirect. Returns the login path while a
  /// result is waiting for the login screen, else null. [signedIn]: a
  /// signed-in user has nothing to sign in to, so the result is dropped.
  String? capture(Uri location, {bool signedIn = false}) {
    var query = location.queryParameters;
    if (!query.containsKey('email_verified') &&
        !_checkedBrowserUrl &&
        (kIsWeb || browserUrl != null)) {
      _checkedBrowserUrl = true;
      query = (browserUrl ?? () => Uri.base)().queryParameters;
    }
    if (query.containsKey('email_verified')) {
      _result = {
        'email_verified': query['email_verified']!,
        'reason': ?query['reason'],
      };
    }
    if (_result == null) return null;
    if (signedIn) {
      _result = null;
      return null;
    }
    // GoRouter may run more than one redirect while the app starts (and
    // the splash waits for the saved sign-in), so keep pointing at login
    // until the login screen has taken the result.
    const login = '/login';
    return location.path == login || location.path == '/' ? null : login;
  }

  /// Hands the result to the login screen once.
  Map<String, String>? take() {
    final result = _result;
    _result = null;
    return result;
  }
}

final emailVerifiedLandingProvider =
    NotifierProvider<EmailVerifiedLanding, Map<String, String>?>(
      EmailVerifiedLanding.new,
    );
