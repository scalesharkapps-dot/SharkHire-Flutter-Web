import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/app_surface.dart';
import '../providers/weekly_goal_provider.dart';
import '../../../../shared/widgets/sea_sheet.dart';

/// "This week: 3 of 5 applications" with a small tank whose water rises
/// with each application. No streaks; it starts again on Monday.
class WeeklyGoalCard extends ConsumerWidget {
  const WeeklyGoalCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final goal = ref.watch(weeklyGoalProvider);
    final done = ref.watch(appliedThisWeekProvider);
    final level = (done / goal).clamp(0.0, 1.0);
    final reached = done >= goal;

    return AppSurface(
      elevated: false,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Semantics(
        label: '$done of $goal applications this week',
        excludeSemantics: true,
        child: Row(
          children: [
            _Tank(level: level),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'This week',
                    style: text.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    '$done of $goal',
                    style: TextStyle(
                      fontFamily: AppFonts.display,
                      fontSize: 26,
                      height: 1.2,
                      color: AppColors.ink,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    reached
                        ? 'Goal reached. Nice work'
                        : '${goal == 1 ? 'application' : 'applications'} · starts again Monday',
                    style: text.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: () => _pickGoal(context, ref, goal),
              child: const Text('Change'),
            ),
          ],
        ),
      ),
    );
  }

  static Future<void> _pickGoal(BuildContext context, WidgetRef ref, int now) {
    return showSeaSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (sheet) {
        final text = Theme.of(sheet).textTheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              0,
              AppSpacing.screenHorizontal,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Weekly goal', style: text.headlineSmall),
                const SizedBox(height: 4),
                Text(
                  'How many jobs do you want to apply to each week? '
                  'Kept on this device.',
                  style: text.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                for (final g in WeeklyGoalNotifier.choices)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('$g applications'),
                    trailing: g == now
                        ? Icon(Icons.check_rounded, color: AppColors.ocean)
                        : null,
                    onTap: () {
                      ref.read(weeklyGoalProvider.notifier).set(g);
                      Navigator.of(sheet).pop();
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Tank extends StatelessWidget {
  const _Tank({required this.level});

  final double level;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return ExcludeSemantics(
      child: Container(
        width: 48,
        height: 64,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.borderStrong, width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: still ? level : 0, end: level),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          builder: (context, v, _) => CustomPaint(
            painter: _WaterPainter(level: v, color: AppColors.oceanTintStrong),
          ),
        ),
      ),
    );
  }
}

class _WaterPainter extends CustomPainter {
  const _WaterPainter({required this.level, required this.color});

  final double level;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (level <= 0) return;
    final top = size.height * (1 - level);
    final path = Path()..moveTo(0, size.height);
    for (var x = 0.0; x <= size.width; x += 2) {
      path.lineTo(x, top + 2.5 * math.sin(x / size.width * 2 * math.pi));
    }
    path
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_WaterPainter old) =>
      old.level != level || old.color != color;
}
