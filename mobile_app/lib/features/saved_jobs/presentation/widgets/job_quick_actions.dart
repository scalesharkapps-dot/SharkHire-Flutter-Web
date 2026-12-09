import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/job_summary.dart';
import '../../../../shared/widgets/job_card.dart';

/// Press and hold a job card: it lifts, a ripple spreads from it and three
/// round buttons fan out above it like fins: Save, Share and Hide.
Future<void> showJobQuickActions(
  BuildContext card, {
  required JobSummary job,
  required bool isSaved,
  required VoidCallback onSave,
  required VoidCallback onHide,
  required VoidCallback onShared,
}) async {
  final box = card.findRenderObject() as RenderBox?;
  if (box == null || !box.hasSize) return;
  final rect = box.localToGlobal(Offset.zero) & box.size;
  HapticFeedback.mediumImpact();
  await Navigator.of(card, rootNavigator: true).push(
    PageRouteBuilder<void>(
      opaque: false,
      barrierDismissible: true,
      barrierColor: const Color(0x52000000),
      barrierLabel: 'Close quick actions',
      transitionDuration: const Duration(milliseconds: 420),
      reverseTransitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (context, a, _) => _QuickActions(
        animation: a,
        rect: rect,
        job: job,
        isSaved: isSaved,
        onSave: onSave,
        onHide: onHide,
        onShared: onShared,
      ),
    ),
  );
}

/// The link people can open to see [job].
String jobLink(JobSummary job) {
  final origin = kIsWeb ? Uri.base.origin : 'https://sharkhire.vercel.app';
  return '$origin/#/jobs/${job.id}';
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({
    required this.animation,
    required this.rect,
    required this.job,
    required this.isSaved,
    required this.onSave,
    required this.onHide,
    required this.onShared,
  });

  final Animation<double> animation;
  final Rect rect;
  final JobSummary job;
  final bool isSaved;
  final VoidCallback onSave;
  final VoidCallback onHide;
  final VoidCallback onShared;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final screen = MediaQuery.sizeOf(context);
    final topRoom = rect.top - MediaQuery.paddingOf(context).top;
    // Fan above the card, or below it when it sits near the top.
    final above = topRoom > 120;
    final anchor = Offset(
      rect.center.dx.clamp(90.0, screen.width - 90),
      above ? rect.top - 8 : rect.bottom + 8,
    );
    void close() => Navigator.of(context).pop();
    final actions = [
      (
        isSaved ? Icons.bookmark_remove_outlined : Icons.bookmark_add_outlined,
        isSaved ? 'Unsave' : 'Save',
        () {
          close();
          onSave();
        },
      ),
      (
        Icons.link_rounded,
        'Share',
        () async {
          await Clipboard.setData(ClipboardData(text: jobLink(job)));
          close();
          onShared();
        },
      ),
      (
        Icons.visibility_off_outlined,
        'Hide',
        () {
          close();
          onHide();
        },
      ),
    ];
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final t = still ? 1.0 : animation.value;
        final lift = Curves.easeOutBack.transform(t.clamp(0.0, 1.0));
        final ripple = Curves.easeOut.transform((t / 0.9).clamp(0.0, 1.0));
        return Stack(
          children: [
            // Ripple spreading out from under the card.
            if (!still && t < 1)
              Positioned.fromRect(
                rect: rect.inflate(24 * ripple),
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20 + 24 * ripple),
                      border: Border.all(
                        color: AppColors.teal.withValues(
                          alpha: 0.6 * (1 - ripple),
                        ),
                        width: 2,
                      ),
                    ),
                  ),
                ),
              ),
            // The card itself, lifted a little.
            Positioned.fromRect(
              rect: rect,
              child: IgnorePointer(
                child: Transform.scale(
                  scale: 1 + 0.03 * lift,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0x33000000),
                          blurRadius: 24 * lift,
                          offset: Offset(0, 10 * lift),
                        ),
                      ],
                    ),
                    child: JobCard(
                      job: job,
                      isSaved: isSaved,
                      onToggleSave: () {},
                    ),
                  ),
                ),
              ),
            ),
            for (final (i, (icon, label, onTap)) in actions.indexed)
              _fin(i, anchor, above, t, icon, label, onTap),
          ],
        );
      },
    );
  }

  Widget _fin(
    int i,
    Offset anchor,
    bool above,
    double t,
    IconData icon,
    String label,
    VoidCallback onTap,
  ) {
    // -40°, 0°, 40° from straight up (or down), each a moment apart.
    final angle = (i - 1) * 40 * math.pi / 180;
    final p = Curves.easeOutBack.transform(
      ((t - i * 0.08) / 0.76).clamp(0.0, 1.0),
    );
    const radius = 64.0, size = 52.0;
    final dir = above ? -1 : 1;
    final dx = math.sin(angle) * radius * p;
    final dy = dir * (math.cos(angle) * radius * p) + dir * 30;
    return Positioned(
      left: anchor.dx + dx - size / 2,
      top: anchor.dy + dy - size / 2,
      child: Opacity(
        opacity: p.clamp(0.0, 1.0),
        child: Tooltip(
          message: label,
          child: Material(
            color: AppColors.ink,
            shape: const CircleBorder(),
            elevation: 4,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: SizedBox.square(
                dimension: size,
                child: Icon(icon, color: AppColors.onInk, size: 22),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
