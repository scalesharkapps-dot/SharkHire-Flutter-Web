import '../../features/authentication/domain/session.dart';
import '../../features/subscription/domain/subscription_status.dart';
import 'app_routes.dart';

/// Decides where a user may go. Returns the path to redirect to, or null to
/// allow [location]. Pure, so it is unit-tested directly.
///
/// Roles only choose *navigation*; the backend still authorises every
/// request (guide §3.4).
///
/// [subscription] is the backend's app-access status; pass null while
/// subscriptions are not enforced. Job seekers without confirmed access
/// (including while it is loading, or after an error) are sent to the
/// paywall, which keeps [fullLocation] to return to afterwards.
String? routeGuard(
  Session session,
  String location, {
  SubscriptionStatus? subscription,
  String? fullLocation,
  bool authReady = true,
}) {
  // The splash decides on its own when to leave.
  if (location == AppRoutes.splash) return null;
  // Email confirmation and password-reset links work in every state.
  if (AppRoutes.authLinkRoutes.contains(location)) return null;

  // The saved sign-in is still being restored (e.g. a browser refresh on a
  // protected page): wait on the splash, remembering the page.
  if (!authReady) return AppRoutes.splashWith(next: fullLocation ?? location);

  final isPublic = AppRoutes.publicRoutes.contains(location);
  // Where to go after signing in, if the user was sent to sign in.
  final next = AppRoutes.safeNext(
    Uri.tryParse(fullLocation ?? location)?.queryParameters['next'],
  );

  switch (session.stage) {
    case SessionStage.signedOut:
      if (isPublic) return null;
      // A fresh visit to Home shows the welcome screen; any other protected
      // page asks to log in and comes back to it afterwards.
      return location == AppRoutes.home
          ? AppRoutes.welcome
          : AppRoutes.loginWith(next: fullLocation ?? location);

    case SessionStage.unverified:
      return location == AppRoutes.verifyEmail ? null : AppRoutes.verifyEmail;

    case SessionStage.needsOnboarding:
      return location == AppRoutes.onboardingPreferences
          ? null
          : AppRoutes.onboardingPreferences;

    case SessionStage.ready:
      // Each role has its own app: admin, employer, or job seeker.
      final home = session.isAdmin
          ? AppRoutes.adminOverview
          : session.isEmployer
          ? AppRoutes.employerOverview
          : AppRoutes.home;
      // Signed-in users never see sign-in or setup screens again; after
      // signing in they continue to the page they had asked for.
      if (isPublic ||
          location == AppRoutes.verifyEmail ||
          location == AppRoutes.onboardingPreferences) {
        return next != null && _allowedFor(session, next) ? next : home;
      }
      if (!_allowedFor(session, location)) return home;
      final needsAccess =
          subscription != null &&
          !session.isAdmin &&
          !session.isEmployer &&
          !subscription.hasAccess;
      if (needsAccess && !AppRoutes.subscriptionFreeRoutes.contains(location)) {
        return AppRoutes.paywall(next: fullLocation ?? location);
      }
      return null;
  }
}

/// Whether a signed-in user's role may open [location] (each role has its
/// own app: admin, employer or job seeker).
bool _allowedFor(Session session, String location) {
  final path = Uri.tryParse(location)?.path ?? location;
  final onAdminRoute = AppRoutes.isAdminRoute(path);
  final onEmployerRoute = AppRoutes.isEmployerRoute(path);
  final onPublicRoute =
      AppRoutes.publicRoutes.contains(path) || path == AppRoutes.verifyEmail;
  if (onPublicRoute) return false;
  return session.isAdmin
      ? onAdminRoute
      : session.isEmployer
      ? onEmployerRoute
      : !onAdminRoute && !onEmployerRoute;
}
