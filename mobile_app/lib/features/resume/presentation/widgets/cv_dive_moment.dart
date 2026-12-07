import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../job_search/presentation/providers/explore_providers.dart';

/// After the CV is saved: the CV sinks into the water, sonar rings spread,
/// and the number of jobs ranked for it counts up. Closes on "See my jobs".
Future<void> showCvDiveMoment(BuildContext context) => showGeneralDialog<void>(
  context: context,
  barrierDismissible: false,
  barrierLabel: 'Your CV is in',
  transitionDuration: const Duration(milliseconds: 250),
  transitionBuilder: (context, a, _, child) =>
      FadeTransition(opacity: a, child: child),
  pageBuilder: (context, _, _) => const CvDiveMoment(),
);

class CvDiveMoment extends ConsumerStatefulWidget {
  const CvDiveMoment({super.key});

  @override
  ConsumerState<CvDiveMoment> createState() => _CvDiveMomentState();
}

class _CvDiveMomentState extends ConsumerState<CvDiveMoment>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _c.value = 1;
    } else {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final jobs = ref.watch(allJobsProvider);
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Spacer(),
                  Text(
                    'Your CV is in',
                    textAlign: TextAlign.center,
                    style: text.headlineLarge,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'We are ranking every job against it',
                    textAlign: TextAlign.center,
                    style: text.bodyLarge?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Flexible(
                    flex: 6,
                    child: AspectRatio(
                      aspectRatio: 1.15,
                      child: ClipRRect(
                        borderRadius: AppRadius.lgAll,
                        child: AnimatedBuilder(
                          animation: _c,
                          builder: (context, _) =>
                              CustomPaint(painter: _DivePainter(_c.value)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  AnimatedBuilder(
                    animation: _c,
                    builder: (context, _) => Opacity(
                      opacity: ((_c.value - 0.55) / 0.2).clamp(0.0, 1.0),
                      child: _Count(jobs: jobs, play: _c.value > 0.55),
                    ),
                  ),
                  const Spacer(),
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('See my jobs'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count({required this.jobs, required this.play});

  final AsyncValue<List<dynamic>> jobs;
  final bool play;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final n = jobs.value?.length;
    if (n == null) {
      return Text(
        jobs.hasError ? 'Your matches are ready' : 'Ranking jobs for you…',
        textAlign: TextAlign.center,
        style: text.titleMedium?.copyWith(color: AppColors.textSecondary),
      );
    }
    return Column(
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(end: play ? n.toDouble() : 0),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          builder: (context, v, _) => Text(
            '${v.round()}',
            textAlign: TextAlign.center,
            style: text.displaySmall?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        Text(
          n == 1 ? 'job ranked for you' : 'jobs ranked for you',
          textAlign: TextAlign.center,
          style: text.bodyLarge?.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

/// Water tank: the CV sinks (0–0.45), then three sonar rings spread from
/// where it went in (0.4–1).
class _DivePainter extends CustomPainter {
  const _DivePainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.white);

    final surface = h * 0.48;
    final wave = Path()..moveTo(0, surface);
    for (var x = 0.0; x <= w; x += 4) {
      wave.lineTo(x, surface + 4 * math.sin(x / 22 + t * math.pi * 3));
    }
    wave
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      wave,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFCBEFF5), Color(0xFFA2E0EA)],
        ).createShader(Rect.fromLTWH(0, surface, w, h - surface)),
    );

    // The CV page sinking.
    final sink = Curves.easeInCubic.transform((t / 0.45).clamp(0.0, 1.0));
    final fade = 1 - ((t - 0.42) / 0.12).clamp(0.0, 1.0);
    if (fade > 0) {
      final pw = w * 0.24, ph = pw * 1.3;
      final top = h * 0.08 + (surface + ph * 0.4 - h * 0.08) * sink;
      final page = Rect.fromLTWH((w - pw) / 2, top, pw, ph);
      canvas.save();
      canvas.clipRect(Offset.zero & size);
      final paint = Paint()..color = AppColors.white.withValues(alpha: fade);
      final rr = RRect.fromRectAndRadius(page, const Radius.circular(8));
      canvas.drawRRect(
        rr.shift(const Offset(0, 3)),
        Paint()..color = AppColors.navy.withValues(alpha: 0.08 * fade),
      );
      canvas.drawRRect(rr, paint);
      canvas.drawRRect(
        rr,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = AppColors.border.withValues(alpha: fade),
      );
      final line = Paint()..strokeCap = StrokeCap.round;
      for (var i = 0; i < 5; i++) {
        final y = page.top + pw * 0.18 + i * pw * 0.17;
        final len = i == 0 ? 0.5 : (i.isEven ? 0.7 : 0.85);
        line
          ..strokeWidth = pw * 0.07
          ..color = (i == 0 ? AppColors.teal : const Color(0xFFE2E8EE))
              .withValues(alpha: fade);
        canvas.drawLine(
          Offset(page.left + pw * 0.15, y),
          Offset(page.left + pw * (0.15 + len * 0.7), y),
          line,
        );
      }
      canvas.restore();
    }

    // Sonar rings from where it went in.
    final centre = Offset(w / 2, surface + h * 0.2);
    for (var i = 0; i < 3; i++) {
      final p = ((t - 0.4 - i * 0.1) / 0.5).clamp(0.0, 1.0);
      if (p == 0 || p == 1) continue;
      canvas.drawCircle(
        centre,
        12 + w * 0.42 * Curves.easeOut.transform(p),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0xFF08707F).withValues(alpha: 0.7 * (1 - p)),
      );
    }
  }

  @override
  bool shouldRepaint(_DivePainter old) => old.t != t;
}
