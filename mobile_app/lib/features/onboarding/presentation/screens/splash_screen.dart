import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/brand_logo.dart';
import '../../../authentication/presentation/providers/session_provider.dart';
import '../../../../shared/widgets/shark_loader.dart';

/// Branded launch screen: the shark mark rises in, the wordmark follows.
/// It stays until the saved sign-in has been restored, then opens [next]
/// (the page the user asked for, e.g. after a browser refresh) or Home.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key, this.next});

  /// Page to open once the session is known.
  final String? next;

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  late final Animation<double> _markFade = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0, 0.6, curve: Curves.easeOut),
  );
  late final Animation<Offset> _markSlide =
      Tween(begin: const Offset(0, 0.08), end: Offset.zero).animate(
        CurvedAnimation(
          parent: _controller,
          curve: const Interval(0, 0.7, curve: Curves.easeOutCubic),
        ),
      );
  late final Animation<double> _textFade = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.35, 1, curve: Curves.easeOut),
  );

  static const double _badgeSize = 132;

  /// Long enough for the logo animation to read, short enough not to delay
  /// start-up (it used to be a fixed 1.8 s on every load).
  static const _minimumShown = Duration(milliseconds: 900);

  /// After this, explain the wait (a sleeping server can take ~30 s).
  static const _slowAfter = Duration(seconds: 4);

  Timer? _slowTimer;
  bool _started = false;
  bool _left = false;
  bool _slow = false;
  late final Future<void> _minimum = Future<void>.delayed(_minimumShown);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;

    // Decode the logo first so it never fades in late.
    // Start anyway after 400ms so a slow load can't stall the launch.
    final logoReady = precacheImage(
      SharkMark.providerFor(context, _badgeSize),
      context,
    );
    Future.any([
      logoReady,
      Future<void>.delayed(const Duration(milliseconds: 400)),
    ]).whenComplete(() {
      if (mounted) _controller.forward();
    });
    _slowTimer = Timer(_slowAfter, () {
      if (mounted && !ref.read(authReadyProvider)) setState(() => _slow = true);
    });
    if (ref.read(authReadyProvider)) _leave();
  }

  /// Opens the requested page (or Home) once the session is known; the
  /// router then applies the usual rules (log in, onboarding, role).
  Future<void> _leave() async {
    if (_left) return;
    _left = true;
    await _minimum;
    if (!mounted) return;
    // Something else already took over (e.g. an email link opened while the
    // splash was showing): don't navigate away from it.
    if (ModalRoute.of(context)?.isCurrent == false) return;
    context.go(AppRoutes.safeNext(widget.next) ?? AppRoutes.home);
  }

  @override
  void dispose() {
    _slowTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authReadyProvider, (_, ready) {
      if (ready) _leave();
    });
    final text = Theme.of(context).textTheme;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.navy,
        body: SafeArea(
          child: SizedBox(
            width: double.infinity,
            child: Column(
              children: [
                const Spacer(flex: 5),
                FadeTransition(
                  opacity: _markFade,
                  child: SlideTransition(
                    position: _markSlide,
                    child: const Hero(
                      tag: brandMarkHeroTag,
                      child: SharkBadge(size: _badgeSize),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),
                FadeTransition(
                  opacity: _textFade,
                  child: Column(
                    children: [
                      const SharkHireWordmark(fontSize: 38, onDark: true),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Upload your CV. Get matched.\nFind your next job.',
                        textAlign: TextAlign.center,
                        style: text.bodyLarge?.copyWith(
                          color: AppColors.white.withValues(alpha: 0.72),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxl),
                      SharkSwim(
                        width: 150,
                        finSize: 18,
                        trackColor: AppColors.white.withValues(alpha: 0.14),
                      ),
                      AnimatedOpacity(
                        opacity: _slow ? 1 : 0,
                        duration: const Duration(milliseconds: 300),
                        child: Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.lg),
                          child: Text(
                            'Connecting to SharkHire…\nThe first visit after a quiet spell can take up to a minute.',
                            textAlign: TextAlign.center,
                            style: text.bodySmall?.copyWith(
                              color: AppColors.white.withValues(alpha: 0.6),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(flex: 6),
                FadeTransition(
                  opacity: _textFade,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
                    child: Text(
                      'by ${AppConstants.companyName}'.toUpperCase(),
                      style: text.labelSmall?.copyWith(
                        color: AppColors.white.withValues(alpha: 0.5),
                        letterSpacing: 2,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
