import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_surface.dart';
import '../providers/applications_provider.dart';
import '../providers/weekly_goal_provider.dart';

/// Weekdays this week (Monday first) on which an application was sent.
final appliedDaysThisWeekProvider = Provider<Set<int>>((ref) {
  final from = startOfWeek(DateTime.now());
  return {
    for (final a in ref.watch(applicationsProvider))
      if (!a.submittedAt.isBefore(from)) a.submittedAt.weekday,
  };
});

/// One bubble per day of this week; days you applied fill with teal, and
/// today's bubble sends a few small bubbles up when it is filled.
class SwimDays extends ConsumerStatefulWidget {
  const SwimDays({super.key});

  @override
  ConsumerState<SwimDays> createState() => _SwimDaysState();
}

class _SwimDaysState extends ConsumerState<SwimDays>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  bool _started = false;

  static const _letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  static const _names = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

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
    final days = ref.watch(appliedDaysThisWeekProvider);
    final today = DateTime.now().weekday;
    final count = days.length;
    final label = count == 0
        ? 'No days with an application yet this week'
        : 'Applied on ${[for (var d = 1; d <= 7; d++)
            if (days.contains(d)) _names[d - 1]].join(', ')}';
    return AppSurface(
      elevated: false,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Semantics(
        label: label,
        excludeSemantics: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Days you applied',
                    style: text.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                Text(
                  count == 1 ? '1 day' : '$count days',
                  style: text.labelMedium?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            AnimatedBuilder(
              animation: _c,
              builder: (context, _) => Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var d = 1; d <= 7; d++)
                    _bubble(
                      d,
                      filled: days.contains(d),
                      today: d == today,
                      text: text,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bubble(
    int day, {
    required bool filled,
    required bool today,
    required TextTheme text,
  }) {
    // Filled bubbles pop in one after another.
    final start = (day - 1) * 0.07;
    final pop = filled
        ? Curves.easeOutBack.transform(
            ((_c.value - start) / 0.4).clamp(0.0, 1.0),
          )
        : 1.0;
    final rise = ((_c.value - 0.45) / 0.55).clamp(0.0, 1.0);
    return SizedBox(
      width: 34,
      child: Column(
        children: [
          SizedBox(
            height: 52,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.bottomCenter,
              children: [
                if (filled && today && rise > 0 && rise < 1)
                  for (final (i, dx) in [(0, -6.0), (1, 5.0), (2, -1.0)])
                    Positioned(
                      bottom: 26 + 26 * rise * (1 + i * 0.3),
                      left: 14 + dx,
                      child: Opacity(
                        opacity: 1 - rise,
                        child: Container(
                          width: 5 - i.toDouble(),
                          height: 5 - i.toDouble(),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.teal),
                          ),
                        ),
                      ),
                    ),
                Transform.scale(
                  scale: filled ? pop : 1,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: filled ? AppColors.teal : Colors.transparent,
                      border: Border.all(
                        color: filled
                            ? AppColors.teal
                            : today
                            ? AppColors.ocean
                            : AppColors.border,
                        width: today ? 2 : 1.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _letters[day - 1],
            style: text.labelSmall?.copyWith(
              color: today ? AppColors.textPrimary : AppColors.textTertiary,
            ),
          ),
        ],
      ),
    );
  }
}
