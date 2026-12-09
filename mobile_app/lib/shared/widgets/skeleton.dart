import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import 'app_surface.dart';

/// A soft teal light sweeps across everything below it, like sunlight
/// moving through water. Wrap a whole loading layout in one [Shimmer].
class Shimmer extends StatefulWidget {
  const Shimmer({super.key, required this.child});

  final Widget child;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1700),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final light = AppColors.isDark
        ? const Color(0x3318ACC3)
        : const Color(0xB3E3F7FA);
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        if (!_c.isAnimating) return child!;
        // The light band travels from off the left edge to off the right.
        final x = -2.0 + 4.0 * _c.value;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) => LinearGradient(
            begin: Alignment(x - 1, -0.4),
            end: Alignment(x + 1, 0.4),
            colors: [const Color(0x00FFFFFF), light, const Color(0x00FFFFFF)],
            stops: const [0.3, 0.5, 0.7],
          ).createShader(bounds),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

/// A rounded placeholder block; inside a [Shimmer] the light passes over it.
class Skeleton extends StatelessWidget {
  const Skeleton({super.key, this.width, this.height = 12, this.radius = 6});

  final double? width;
  final double height;
  final double radius;

  static Color get _from =>
      AppColors.isDark ? const Color(0xFF19212A) : const Color(0xFFE6EDF3);
  static Color get _to =>
      AppColors.isDark ? const Color(0xFF232C36) : const Color(0xFFF2F6F9);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Color.lerp(_from, _to, 0.2),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// Loading placeholder matching the JobCard layout.
class JobCardSkeleton extends StatelessWidget {
  const JobCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const AppSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Skeleton(width: 44, height: 44, radius: 12),
              SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Skeleton(width: 180, height: 14),
                    SizedBox(height: AppSpacing.sm),
                    Skeleton(width: 110),
                  ],
                ),
              ),
              Skeleton(width: 46, height: 46, radius: 23),
            ],
          ),
          SizedBox(height: AppSpacing.lg),
          Skeleton(width: 200),
          SizedBox(height: AppSpacing.sm),
          Skeleton(width: 120),
          SizedBox(height: AppSpacing.sm),
          Skeleton(width: 160),
          SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Skeleton(width: 96, height: 24, radius: 12),
              Spacer(),
              Skeleton(width: 20, height: 22, radius: 4),
            ],
          ),
        ],
      ),
    );
  }
}

/// A vertical list of [count] job skeletons with standard spacing.
class JobListSkeleton extends StatelessWidget {
  const JobListSkeleton({super.key, this.count = 3});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      child: Column(
        children: [
          for (var i = 0; i < count; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.md),
            const JobCardSkeleton(),
          ],
        ],
      ),
    );
  }
}
