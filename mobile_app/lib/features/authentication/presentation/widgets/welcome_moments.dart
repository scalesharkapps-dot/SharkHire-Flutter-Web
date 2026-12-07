import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/bold_kit.dart';

/// Plays [duration] once after [delay]; finished at once with reduced motion.
mixin _PlayOnce<T extends StatefulWidget>
    on State<T>, SingleTickerProviderStateMixin<T> {
  Duration get duration;
  Duration get delay;

  late final AnimationController c = AnimationController(
    vsync: this,
    duration: duration,
  );
  bool _started = false;
  Timer? _timer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      c.value = 1;
    } else {
      _timer = Timer(delay, () {
        if (mounted) c.forward();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    c.dispose();
    super.dispose();
  }
}

/// Next to the CV tile: three example jobs slide out of it, best match
/// first, each score counting up. Shows what the app does at a glance.
class RankedJobsPreview extends StatefulWidget {
  const RankedJobsPreview({super.key});

  static const examples = [
    ('Flutter Developer', 92),
    ('Mobile Engineer', 86),
    ('App Developer', 78),
  ];

  @override
  State<RankedJobsPreview> createState() => _RankedJobsPreviewState();
}

class _RankedJobsPreviewState extends State<RankedJobsPreview>
    with SingleTickerProviderStateMixin, _PlayOnce {
  @override
  Duration get duration => const Duration(milliseconds: 1400);
  @override
  Duration get delay => const Duration(milliseconds: 450);

  @override
  Widget build(BuildContext context) {
    const rows = RankedJobsPreview.examples;
    return Semantics(
      label: 'Upload once. Every job worldwide is ranked for you.',
      excludeSemantics: true,
      child: AnimatedBuilder(
        animation: c,
        builder: (context, _) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [for (var i = 0; i < rows.length; i++) _row(i, rows[i])],
        ),
      ),
    );
  }

  Widget _row(int i, (String, int) job) {
    final t = Curves.easeOutCubic.transform(
      ((c.value - i * 0.18) / 0.5).clamp(0.0, 1.0),
    );
    return Opacity(
      opacity: t,
      child: Transform.translate(
        // Slides out from the CV tile on the left.
        offset: Offset(-24 * (1 - t), 0),
        child: SizedBox(
          height: 26,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  job.$1,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: i == 0 ? Bold.ink : Bold.muted,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${(job.$2 * t).round()}%',
                style: const TextStyle(
                  fontFamily: AppFonts.label,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: Bold.accent,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Jobs from …" line: the site names light up one after another, once,
/// like a sonar sweep passing over them.
class JobSourcesLine extends StatefulWidget {
  const JobSourcesLine({super.key});

  static const sources = [
    'LinkedIn',
    'Indeed',
    'Glassdoor',
    'ZipRecruiter',
    'Monster',
    'CareerBuilder',
  ];

  @override
  State<JobSourcesLine> createState() => _JobSourcesLineState();
}

class _JobSourcesLineState extends State<JobSourcesLine>
    with SingleTickerProviderStateMixin, _PlayOnce {
  @override
  Duration get duration => const Duration(milliseconds: 2200);
  @override
  Duration get delay => const Duration(milliseconds: 900);

  @override
  Widget build(BuildContext context) {
    const names = JobSourcesLine.sources;
    final style = Theme.of(context).textTheme.bodySmall;
    return Semantics(
      label: 'Jobs from ${names.join(', ')} and more',
      excludeSemantics: true,
      child: AnimatedBuilder(
        animation: c,
        builder: (context, _) => Text.rich(
          TextSpan(
            children: [
              const TextSpan(text: 'Jobs from '),
              for (var i = 0; i < names.length; i++)
                TextSpan(
                  text: i < names.length - 1 ? '${names[i]}, ' : names[i],
                  style: TextStyle(
                    color: Color.lerp(Bold.ink, Bold.accent, _glow(i)),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              const TextSpan(text: ' & more'),
            ],
          ),
          textAlign: TextAlign.center,
          style: style?.copyWith(color: Bold.muted, height: 1.45),
        ),
      ),
    );
  }

  /// 0–1: how lit name [i] is while the sweep passes it.
  double _glow(int i) {
    if (c.value == 0 || c.value == 1) return 0;
    final n = JobSourcesLine.sources.length;
    final centre = (i + 0.5) / n;
    return 1 - ((c.value - centre).abs() * n / 1.4).clamp(0.0, 1.0);
  }
}
