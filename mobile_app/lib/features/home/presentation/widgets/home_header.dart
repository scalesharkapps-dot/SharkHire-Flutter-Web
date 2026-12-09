import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../shared/widgets/rolling_hint.dart';
import '../../../../shared/widgets/count_up_text.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_formatters.dart';
import '../../../../shared/widgets/app_search_bar.dart';

/// Top of Home: brand row, greeting, job search and the user's job-search
/// statistics. Light and quiet so the jobs below carry the page.
class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.firstName,
    required this.initials,
    required this.strongMatches,
    required this.savedCount,
    required this.appliedCount,
    this.unreadCount = 0,
    this.onSearchTap,
    this.onNotificationsTap,
    this.onAvatarTap,
    this.onSavedTap,
    this.onAppliedTap,
  });

  final String firstName;
  final String initials;
  final int strongMatches;
  final int savedCount;
  final int appliedCount;

  /// Unread notifications: the bell rings and the count pops in when it
  /// goes up.
  final int unreadCount;
  final VoidCallback? onSearchTap;
  final VoidCallback? onNotificationsTap;
  final VoidCallback? onAvatarTap;
  final VoidCallback? onSavedTap;
  final VoidCallback? onAppliedTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final topInset = MediaQuery.paddingOf(context).top;

    final divider = VerticalDivider(
      width: 1,
      indent: 6,
      endIndent: 6,
      color: AppColors.bandLine,
    );

    // Signal: the navy band carries the page's identity; jobs sit below it.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Container(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screenHorizontal,
          topInset + AppSpacing.md,
          AppSpacing.screenHorizontal,
          AppSpacing.xl,
        ),
        color: AppColors.band,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _dateLabel(DateTime.now()),
                        style: text.labelMedium?.copyWith(
                          color: AppColors.bandMuted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${DateFormatters.greeting()}, $firstName.',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.headlineMedium?.copyWith(
                          color: AppColors.bandInk,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                _BellButton(count: unreadCount, onTap: onNotificationsTap),
                const SizedBox(width: AppSpacing.sm),
                _Avatar(initials: initials, onTap: onAvatarTap),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),

            // Search entry
            AppSearchBar(
              hint: 'Search jobs, companies or skills',
              rollingHints: RollingHint.jobExamples,
              onTap: onSearchTap,
              dark: AppColors.isDark,
            ),
            const SizedBox(height: AppSpacing.lg),

            // Statistics strip, on the band.
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.bandLine)),
              ),
              child: Padding(
                padding: const EdgeInsets.only(top: AppSpacing.md),
                child: IntrinsicHeight(
                  child: Row(
                    children: [
                      Expanded(
                        child: _Stat(
                          value: '$strongMatches',
                          label: 'Top matches',
                          highlight: true,
                          onTap: onSearchTap,
                        ),
                      ),
                      divider,
                      Expanded(
                        child: _Stat(
                          value: '$savedCount',
                          label: 'Saved',
                          onTap: onSavedTap,
                        ),
                      ),
                      divider,
                      Expanded(
                        child: _Stat(
                          value: '$appliedCount',
                          label: 'Applied',
                          onTap: onAppliedTap,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _dateLabel(DateTime d) {
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${days[d.weekday - 1]}, ${d.day} ${months[d.month - 1]}';
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.value,
    required this.label,
    this.onTap,
    this.highlight = false,
  });

  final String value;
  final String label;
  final VoidCallback? onTap;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.lgAll,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Counts up to the number when Home opens or it changes.
            CountUpText(
              int.tryParse(value) ?? 0,
              style: text.headlineMedium?.copyWith(
                fontSize: 24,
                height: 1.1,
                color: highlight ? AppColors.teal : AppColors.bandInk,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.bodySmall?.copyWith(color: AppColors.bandMuted),
            ),
          ],
        ),
      ),
    );
  }
}

/// Notification bell. When the unread count goes up (or Home opens with
/// unread ones) the bell swings a few times and the count pops in.
class _BellButton extends StatefulWidget {
  const _BellButton({required this.count, this.onTap});

  final int count;
  final VoidCallback? onTap;

  @override
  State<_BellButton> createState() => _BellButtonState();
}

class _BellButtonState extends State<_BellButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ring = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (widget.count > 0) _play();
  }

  @override
  void didUpdateWidget(_BellButton old) {
    super.didUpdateWidget(old);
    if (widget.count > old.count) _play();
  }

  void _play() {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _ring.value = 1;
    } else {
      _ring.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _ring.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.count;
    return Tooltip(
      message: 'Notifications',
      child: Material(
        color: AppColors.bandSoft,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
        child: InkWell(
          onTap: widget.onTap,
          customBorder: const RoundedRectangleBorder(
            borderRadius: AppRadius.lgAll,
          ),
          child: SizedBox.square(
            dimension: 48,
            child: AnimatedBuilder(
              animation: _ring,
              builder: (context, _) {
                final t = _ring.value;
                // Swings that die down over the first 70%.
                final swing = t >= 0.7
                    ? 0.0
                    : math.sin(t / 0.7 * 4 * math.pi) * 0.32 * (1 - t / 0.7);
                final pop = Curves.elasticOut.transform(
                  ((t - 0.2) / 0.8).clamp(0.0, 1.0),
                );
                return Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    Transform.rotate(
                      angle: swing,
                      alignment: const Alignment(0, -0.8),
                      child: Icon(
                        Icons.notifications_none_rounded,
                        color: AppColors.bandInk,
                        size: 22,
                      ),
                    ),
                    if (n > 0)
                      Positioned(
                        top: 6,
                        right: 5,
                        child: Transform.scale(
                          scale: _ring.isDismissed ? 1 : pop,
                          child: Container(
                            constraints: const BoxConstraints(minWidth: 18),
                            height: 18,
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppColors.teal,
                              borderRadius: BorderRadius.circular(9),
                              border: Border.all(
                                color: AppColors.bandSoft,
                                width: 2,
                              ),
                            ),
                            child: Text(
                              n > 9 ? '9+' : '$n',
                              style: const TextStyle(
                                fontFamily: AppFonts.label,
                                fontWeight: FontWeight.w600,
                                fontSize: 10,
                                height: 1,
                                color: AppColors.navy,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.initials, this.onTap});

  final String initials;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Profile',
      child: Material(
        color: AppColors.bandSoft,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox.square(
            dimension: 48,
            child: Center(
              child: Text(
                initials,
                style: TextStyle(
                  fontFamily: AppFonts.label,
                  fontWeight: FontWeight.w600,
                  color: AppColors.bandInk,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
