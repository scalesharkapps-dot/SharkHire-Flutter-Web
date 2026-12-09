import 'dart:math' as math;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import 'brand_logo.dart';
import 'shark_fin.dart';

/// One bottom-navigation tab.
class ShellTab {
  const ShellTab(this.label, this.icon, this.selectedIcon);
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Job seeker tabs (guide §3.10 A): Home | Explore | Saved | Profile.
const seekerTabs = [
  ShellTab('Home', Icons.home_outlined, Icons.home_rounded),
  ShellTab('Explore', Icons.explore_outlined, Icons.explore_rounded),
  ShellTab('Saved', Icons.bookmark_border_rounded, Icons.bookmark_rounded),
  ShellTab('Profile', Icons.person_outline_rounded, Icons.person_rounded),
];

/// Employer tabs (mockup 4.5): Overview | Jobs | Applicants | Company.
const employerTabs = [
  ShellTab(
    'Overview',
    Icons.space_dashboard_outlined,
    Icons.space_dashboard_rounded,
  ),
  ShellTab('Jobs', Icons.work_outline_rounded, Icons.work_rounded),
  ShellTab('Applicants', Icons.groups_outlined, Icons.groups_rounded),
  ShellTab('Company', Icons.apartment_outlined, Icons.apartment_rounded),
];

/// Admin tabs (guide §3.7, on mobile): Overview | Jobs | Users | More.
const adminTabs = [
  ShellTab(
    'Overview',
    Icons.space_dashboard_outlined,
    Icons.space_dashboard_rounded,
  ),
  ShellTab('Jobs', Icons.fact_check_outlined, Icons.fact_check_rounded),
  ShellTab('Users', Icons.people_outline_rounded, Icons.people_rounded),
  ShellTab('More', Icons.grid_view_rounded, Icons.grid_view_rounded),
];

/// Scaffold with a persistent bottom navigation bar. Each tab keeps its own
/// navigation stack (GoRouter `StatefulShellRoute`).
class MainNavigationShell extends StatelessWidget {
  const MainNavigationShell({
    super.key,
    required this.navigationShell,
    this.tabs = seekerTabs,
    this.badges = const {},
  });

  final StatefulNavigationShell navigationShell;
  final List<ShellTab> tabs;

  /// Counts shown on tabs, by tab index (e.g. saved jobs on Saved).
  final Map<int, int> badges;

  Widget _icon(int index, IconData icon) {
    final count = badges[index] ?? 0;
    if (count <= 0) return Icon(icon);
    return Badge(
      label: TweenAnimationBuilder<double>(
        // Pops in when the count changes (a job was saved).
        key: ValueKey(count),
        tween: Tween(begin: 0.6, end: 1),
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        builder: (context, s, child) => Transform.scale(scale: s, child: child),
        child: Text('$count'),
      ),
      backgroundColor: AppColors.teal,
      textColor: AppColors.navy,
      child: Icon(icon),
    );
  }

  void _onTap(int index) {
    navigationShell.goBranch(
      index,
      // Tapping the active tab again returns it to its first screen.
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  /// From this width the app uses a side rail instead of a bottom bar.
  static const double railBreakpoint = 900;

  /// From this width the rail shows labels (sidebar).
  static const double sidebarBreakpoint = 1200;

  /// Content never stretches wider than this on large screens.
  static const double maxContentWidth = 1080;

  @override
  Widget build(BuildContext context) {
    FinTarget.tabCount = tabs.length;
    final width = MediaQuery.sizeOf(context).width;
    if (width < railBreakpoint) {
      return Scaffold(
        body: navigationShell,
        // Signal: navy bar (see navigationBarTheme), hairline on dark only.
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.nav,
            border: Border(
              top: BorderSide(
                color: AppColors.isDark ? AppColors.bandLine : AppColors.nav,
              ),
            ),
          ),
          child: Stack(
            // Only the job seeker bar takes flying fins (one key at a time).
            key: identical(tabs, seekerTabs) ? FinTarget.barKey : null,
            clipBehavior: Clip.none,
            children: [
              NavigationBar(
                selectedIndex: navigationShell.currentIndex,
                onDestinationSelected: _onTap,
                destinations: [
                  for (final (i, t) in tabs.indexed)
                    NavigationDestination(
                      icon: _icon(i, t.icon),
                      selectedIcon: _icon(i, t.selectedIcon),
                      label: t.label,
                    ),
                ],
              ),
              // The signature fin rides the top edge above the open tab
              // and glides to the next one.
              _TabFin(index: navigationShell.currentIndex, count: tabs.length),
            ],
          ),
        ),
      );
    }

    // Tablet and desktop: side navigation, centred content column.
    final extended = width >= sidebarBreakpoint;
    return Scaffold(
      body: Row(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.surface,
              border: Border(right: BorderSide(color: AppColors.border)),
            ),
            child: SafeArea(
              right: false,
              child: NavigationRail(
                extended: extended,
                minExtendedWidth: 232,
                selectedIndex: navigationShell.currentIndex,
                onDestinationSelected: _onTap,
                labelType: extended
                    ? NavigationRailLabelType.none
                    : NavigationRailLabelType.all,
                leading: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.lg,
                    AppSpacing.lg,
                    AppSpacing.xxl,
                  ),
                  child: extended
                      ? const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SharkMark(size: 30),
                            SizedBox(width: AppSpacing.sm),
                            SharkHireWordmark(fontSize: 19),
                          ],
                        )
                      : const SharkMark(size: 32),
                ),
                destinations: [
                  for (final (i, t) in tabs.indexed)
                    NavigationRailDestination(
                      icon: _icon(i, t.icon),
                      selectedIcon: _icon(i, t.selectedIcon),
                      label: Text(t.label),
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: maxContentWidth),
                child: navigationShell,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The signature fin over the open tab. Changing tab, a teal drop stretches
/// from the old tab toward the new one (the front edge leads, the back
/// edge follows), then snaps into the fin.
class _TabFin extends StatefulWidget {
  const _TabFin({required this.index, required this.count});

  final int index;
  final int count;

  @override
  State<_TabFin> createState() => _TabFinState();
}

class _TabFinState extends State<_TabFin> with SingleTickerProviderStateMixin {
  static const _finWidth = 20.0;

  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 460),
    value: 1,
  );
  late int _from = widget.index;

  @override
  void didUpdateWidget(_TabFin old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index) {
      _from = old.index;
      if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
        _c.value = 1;
      } else {
        _c.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Positioned.fill(
    child: LayoutBuilder(
      builder: (context, box) {
        final slot = box.maxWidth / widget.count;
        double centre(int i) => slot * (i + 0.5);
        return AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = _c.value;
            final a = centre(_from), b = centre(widget.index);
            final lead = a + (b - a) * Curves.easeOutCubic.transform(t);
            final back = ((t - 0.15) / 0.85).clamp(0.0, 1.0);
            final trail = a + (b - a) * Curves.easeInOutCubic.transform(back);
            final left = math.min(lead, trail);
            final right = math.max(lead, trail);
            final moving = t > 0 && t < 1 && a != b;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                if (moving)
                  Positioned(
                    left: left - 6,
                    width: right - left + 12,
                    top: -2,
                    height: 4,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.teal.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                Positioned(
                  left: lead - _finWidth / 2,
                  top: -_finWidth * 16 / 24 + 1,
                  child: const ExcludeSemantics(
                    child: SharkFin(width: _finWidth),
                  ),
                ),
              ],
            );
          },
        );
      },
    ),
  );
}
