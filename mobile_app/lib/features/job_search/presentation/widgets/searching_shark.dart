import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/shark_mascot/shark_mascot.dart';

/// Explore's search loader: the detective shark sweeping its magnifier,
/// what is being searched for, and three stepping dots.
class SearchingShark extends StatelessWidget {
  const SearchingShark({super.key, this.query, this.city, this.remote = false});

  final String? query;
  final String? city;
  final bool remote;

  /// "Looking for remote designer jobs in Hyderabad".
  static String titleFor({String? query, String? city, bool remote = false}) {
    final q = query?.trim() ?? '';
    final what = [if (remote) 'remote', if (q.length >= 2) q, 'jobs'].join(' ');
    return city == null ? 'Looking for $what' : 'Looking for $what in $city';
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final title = titleFor(query: query, city: city, remote: remote);
    return Semantics(
      liveRegion: true,
      label: title,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.lg),
        child: Column(
          children: [
            const SharkMascot(role: SharkRole.reader, width: 150),
            const SizedBox(height: AppSpacing.xs),
            Text(title, textAlign: TextAlign.center, style: text.titleSmall),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              'Checking job boards for the newest roles',
              textAlign: TextAlign.center,
              style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.md),
            const _SteppingDots(),
          ],
        ),
      ),
    );
  }
}

class _SteppingDots extends StatefulWidget {
  const _SteppingDots();

  @override
  State<_SteppingDots> createState() => _SteppingDotsState();
}

class _SteppingDotsState extends State<_SteppingDots>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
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
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, _) {
      final active = (_c.value * 3).floor() % 3;
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: i == active ? 16 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: i == active ? AppColors.teal : AppColors.border,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ],
        ],
      );
    },
  );
}
