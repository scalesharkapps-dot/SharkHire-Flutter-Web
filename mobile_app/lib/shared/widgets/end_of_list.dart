import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import 'shark_mascot/shark_mascot.dart';

/// The bottom of a finished job list: the shark peeks up from below with a
/// calm note, so the list doesn't just stop.
class EndOfList extends StatelessWidget {
  const EndOfList({super.key, required this.count, this.note});

  /// How many jobs the list showed.
  final int count;

  /// Second line; defaults to a note that new jobs are checked often.
  final String? note;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    const peek = 64.0;
    return Semantics(
      container: true,
      child: Column(
        children: [
          Text(
            count == 1
                ? "You've seen the only job here"
                : "You've seen all $count jobs",
            style: text.titleSmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 2),
          Text(
            note ??
                'New jobs come in through the day. Pull down to check again',
            style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.sm),
          // Only the top of the shark shows, as if it rose from the water.
          ClipRect(
            child: SizedBox(
              height: peek,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: still ? 0 : 1, end: 0),
                duration: const Duration(milliseconds: 700),
                curve: Curves.easeOutBack,
                builder: (context, v, child) => Transform.translate(
                  offset: Offset(0, v * peek),
                  child: child,
                ),
                child: const OverflowBox(
                  alignment: Alignment.topCenter,
                  maxHeight: 100,
                  child: SharkMascot(width: 140, cycles: 2),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
