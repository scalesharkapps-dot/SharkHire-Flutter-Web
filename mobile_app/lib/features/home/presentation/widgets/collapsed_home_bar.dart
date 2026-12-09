import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

/// Slim navy bar that takes over from the big Home header as it scrolls
/// away: the greeting, small, and a search button. Fades in, never jumps.
class CollapsedHomeBar extends StatelessWidget {
  const CollapsedHomeBar({
    super.key,
    required this.scroll,
    required this.title,
    this.onSearchTap,
  });

  final ScrollController scroll;
  final String title;
  final VoidCallback? onSearchTap;

  /// Scroll distance at which the bar starts to appear, and over which it
  /// fades fully in.
  static const double startAt = 150;
  static const double fadeOver = 70;
  static const double height = 56;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return AnimatedBuilder(
      animation: scroll,
      builder: (context, child) {
        final offset = scroll.hasClients ? scroll.offset : 0.0;
        final t = ((offset - startAt) / fadeOver).clamp(0.0, 1.0);
        if (t == 0) return const SizedBox.shrink();
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, -8 * (1 - t)),
            child: child,
          ),
        );
      },
      child: Material(
        color: AppColors.band,
        elevation: 2,
        shadowColor: Colors.black26,
        child: SizedBox(
          height: top + height,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              top,
              AppSpacing.sm,
              0,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(
                      context,
                    ).textTheme.titleMedium?.copyWith(color: AppColors.bandInk),
                  ),
                ),
                IconButton(
                  tooltip: 'Search jobs',
                  onPressed: onSearchTap,
                  icon: Icon(Icons.search_rounded, color: AppColors.bandInk),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
