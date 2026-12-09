import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Where the last tapped job card sat on screen, so its page can grow out
/// of it. Keyed by job id: a page only grows from its own card.
abstract final class CardOrigin {
  static String? _id;
  static Rect? _rect;

  /// Call from the card's onTap, before navigating.
  static void remember(BuildContext card, String id) {
    final box = card.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return;
    _id = id;
    _rect = box.localToGlobal(Offset.zero) & box.size;
  }

  static Rect? forId(String id) => _id == id ? _rect : null;
}

/// Job page that grows out of the card that was tapped ("container
/// transform"): the card's outline expands to fill the screen while the
/// page fades in. Without a card (deep link, notification) or with reduced
/// motion it uses a plain fade-up.
CustomTransitionPage<void> cardGrowPage({
  required GoRouterState state,
  required String id,
  required Widget child,
}) {
  final origin = CardOrigin.forId(id);
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 420),
    reverseTransitionDuration: const Duration(milliseconds: 340),
    transitionsBuilder: (context, animation, secondary, child) {
      final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (origin == null || still) {
        final curve = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curve,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, 0.04),
              end: Offset.zero,
            ).animate(curve),
            child: child,
          ),
        );
      }
      return _CardGrow(animation: animation, origin: origin, child: child);
    },
  );
}

class _CardGrow extends StatelessWidget {
  const _CardGrow({
    required this.animation,
    required this.origin,
    required this.child,
  });

  final Animation<double> animation;
  final Rect origin;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final size = MediaQuery.sizeOf(context);
        final full = Offset.zero & size;
        final t = Curves.fastOutSlowIn.transform(animation.value);
        final rect = Rect.lerp(origin, full, t)!;
        final radius = 20 * (1 - t);
        // The page shows through once the shape has started to grow.
        final fade = ((animation.value - 0.15) / 0.45).clamp(0.0, 1.0);
        return ClipPath(
          clipper: _RectClip(rect, radius),
          child: ColoredBox(
            color: Theme.of(context).scaffoldBackgroundColor,
            child: Opacity(opacity: fade, child: child),
          ),
        );
      },
      child: child,
    );
  }
}

class _RectClip extends CustomClipper<Path> {
  const _RectClip(this.rect, this.radius);

  final Rect rect;
  final double radius;

  @override
  Path getClip(Size size) =>
      Path()..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));

  @override
  bool shouldReclip(_RectClip old) => old.rect != rect || old.radius != radius;
}
