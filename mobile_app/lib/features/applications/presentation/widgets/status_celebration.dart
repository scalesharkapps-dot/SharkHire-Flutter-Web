import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/storage/device_prefs.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/models/job_summary.dart';
import '../../data/models/application.dart';
import '../providers/applications_provider.dart';

/// Watches the seeker's applications and, when one has moved to an
/// interview or an offer since this device last looked, shows a short
/// celebration: bubbles rise and a calendar pops in. The last seen status
/// of each application is kept on this device only.
class StatusCelebration extends ConsumerStatefulWidget {
  const StatusCelebration({super.key, required this.child});

  final Widget child;

  static const prefsKey = 'seen_application_statuses';

  @override
  ConsumerState<StatusCelebration> createState() => _StatusCelebrationState();
}

class _StatusCelebrationState extends ConsumerState<StatusCelebration> {
  bool _checking = false;

  static const _worthIt = {
    ApplicationStatus.interview,
    ApplicationStatus.accepted,
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _check(ref.read(applicationsProvider));
    });
  }

  Future<void> _check(List<JobApplication> apps) async {
    if (_checking || apps.isEmpty) return;
    _checking = true;
    try {
      final prefs = ref.read(devicePrefsProvider);
      final raw = await prefs.read(StatusCelebration.prefsKey);
      Map<String, dynamic>? seen;
      try {
        seen = raw == null ? null : jsonDecode(raw) as Map<String, dynamic>;
      } catch (_) {
        seen = null;
      }
      JobApplication? news;
      if (seen != null) {
        for (final a in apps) {
          if (_worthIt.contains(a.status) && seen[a.id] != a.status.apiValue) {
            news = a;
            break;
          }
        }
      }
      await prefs.write(
        StatusCelebration.prefsKey,
        jsonEncode({for (final a in apps) a.id: a.status.apiValue}),
      );
      if (news != null && mounted) await _show(news);
    } finally {
      _checking = false;
    }
  }

  Future<void> _show(JobApplication app) => showDialog<void>(
    context: context,
    builder: (_) => _CelebrationDialog(app: app),
  );

  @override
  Widget build(BuildContext context) {
    ref.listen(applicationsProvider, (_, apps) => _check(apps));
    return widget.child;
  }
}

class _CelebrationDialog extends StatefulWidget {
  const _CelebrationDialog({required this.app});

  final JobApplication app;

  @override
  State<_CelebrationDialog> createState() => _CelebrationDialogState();
}

class _CelebrationDialogState extends State<_CelebrationDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _c.value = 1;
    } else if (!_c.isAnimating && _c.value == 0) {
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
    final app = widget.app;
    final offer = app.status == ApplicationStatus.accepted;
    final title = offer ? 'You got an offer' : 'You have an interview';
    final line = offer
        ? '${app.job.companyName} accepted your application for ${app.job.title}.'
        : '${app.job.companyName} wants to talk about ${app.job.title}.';
    return Dialog(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 140,
              child: AnimatedBuilder(
                animation: _c,
                builder: (context, _) => CustomPaint(
                  painter: _BubblesPainter(_c.value),
                  child: Center(
                    child: Transform.scale(
                      scale: Curves.elasticOut.transform(
                        (_c.value / 0.6).clamp(0.0, 1.0),
                      ),
                      child: Icon(
                        offer
                            ? Icons.workspace_premium_outlined
                            : Icons.event_available_outlined,
                        size: 64,
                        color: AppColors.isDark
                            ? AppColors.teal
                            : AppColors.ocean,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(title, style: text.headlineSmall, textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.sm),
            Text(
              line,
              textAlign: TextAlign.center,
              style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.xl),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  context.push(AppRoutes.applicationDetails(app.id));
                },
                child: const Text('View application'),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bubbles rising from the bottom, drifting side to side as they go.
class _BubblesPainter extends CustomPainter {
  _BubblesPainter(this.t);

  final double t;

  static final _bubbles = List.generate(14, (i) {
    final r = math.Random(i * 7 + 3);
    return (
      x: r.nextDouble(),
      size: 3 + r.nextDouble() * 6,
      delay: r.nextDouble() * 0.35,
      sway: 4 + r.nextDouble() * 8,
    );
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    for (final b in _bubbles) {
      final p = ((t - b.delay) / (1 - b.delay)).clamp(0.0, 1.0);
      if (p <= 0 || p >= 1) continue;
      final y = size.height * (1 - p);
      final x = size.width * b.x + math.sin(p * math.pi * 3) * b.sway;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = AppColors.teal.withValues(alpha: 0.7 * (1 - p));
      canvas.drawCircle(Offset(x, y), b.size, paint);
    }
  }

  @override
  bool shouldRepaint(_BubblesPainter old) => old.t != t;
}
