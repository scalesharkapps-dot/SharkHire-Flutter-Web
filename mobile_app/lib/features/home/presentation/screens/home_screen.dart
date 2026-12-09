import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/storage/device_prefs.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../job_search/data/mock_jobs.dart';
import '../../../../shared/widgets/shark_refresh.dart';
import '../../../../shared/models/job_summary.dart';
import '../../../../shared/widgets/fade_in_up.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../applications/presentation/providers/applications_provider.dart';
import '../../../applications/presentation/widgets/status_celebration.dart';
import '../../../job_matches/presentation/providers/job_matches_providers.dart';
import '../../../job_search/presentation/providers/explore_providers.dart';
import '../../../notifications/presentation/providers/notifications_provider.dart';
import '../../../profile/presentation/providers/current_user_provider.dart';
import '../../../saved_jobs/presentation/providers/saved_jobs_provider.dart';
import '../../../saved_jobs/presentation/widgets/async_job_sliver.dart';
import '../../../subscription/presentation/widgets/subscription_widgets.dart';
import '../providers/home_providers.dart';
import '../widgets/home_header.dart';
import '../widgets/home_sections.dart';
import '../widgets/collapsed_home_bar.dart';
import '../widgets/fish_school.dart';
import '../widgets/new_jobs_pill.dart';
import '../../../../core/utils/date_formatters.dart';

/// Personalised job seeker dashboard (project guide §3.10 "Home").
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  /// How often Home quietly checks for new jobs while it is open.
  static const recheckEvery = Duration(minutes: 10);

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _scroll = ScrollController();
  Timer? _recheck;

  /// Recommended job ids already on screen, to tell which ones are new.
  Set<String>? _seen;

  /// New jobs that arrived while the user was scrolled down.
  int _fresh = 0;

  /// New matches since the last visit on this device (the school of fish).
  int _school = 0;
  static const _seenJobsKey = 'home_seen_job_ids';

  /// First Home visit on this device: the job cards surface one by one.
  bool _intro = false;
  static const _introKey = 'home_intro_seen';

  @override
  void initState() {
    super.initState();
    _recheck = Timer.periodic(
      HomeScreen.recheckEvery,
      (_) => ref.invalidate(allJobsProvider),
    );
    _scroll.addListener(() {
      if (_fresh > 0 && _scroll.offset < 120) setState(() => _fresh = 0);
    });
    final prefs = ref.read(devicePrefsProvider);
    prefs.read(_introKey).then((seen) {
      if (seen != null || !mounted) return;
      setState(() => _intro = true);
      prefs.write(_introKey, '1');
    });
  }

  @override
  void dispose() {
    _recheck?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  /// Counts matches not seen on this device's last visit, then remembers
  /// this visit's matches. The very first visit counts nothing.
  Future<void> _compareWithLastVisit(Set<String> ids) async {
    final prefs = ref.read(devicePrefsProvider);
    final before = await prefs.read(_seenJobsKey);
    await prefs.write(_seenJobsKey, ids.join(','));
    if (before == null || !mounted) return;
    final known = before.split(',').toSet();
    final added = ids.difference(known).length;
    if (added > 0) setState(() => _school = added);
  }

  void _toTop() {
    setState(() => _fresh = 0);
    _scroll.animateTo(
      0,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    // New jobs don't push the list around: while scrolled down, a pill says
    // how many arrived and takes you up to them.
    ref.listen(recommendedJobsProvider, (_, next) {
      final jobs = next.value;
      if (jobs == null) return;
      final ids = {for (final j in jobs) j.id};
      if (_seen == null) _compareWithLastVisit(ids);
      final added = _seen == null ? 0 : ids.difference(_seen!).length;
      _seen = ids;
      if (added > 0 && _scroll.hasClients && _scroll.offset > 400) {
        setState(() => _fresh = added);
      }
    });
    final user = ref.watch(currentUserProvider);
    final recommended = ref.watch(recommendedJobsProvider);
    final recent = ref.watch(recentJobsProvider);
    final savedCount = ref.watch(savedJobIdsProvider).length;
    final strongMatches = ref.watch(strongMatchCountProvider);

    Future<void> refresh() async {
      ref.invalidate(allJobsProvider);
      await ref.read(allJobsProvider.future).catchError((_) => <JobSummary>[]);
    }

    void openCategory(String category) {
      ref.read(exploreControllerProvider.notifier)
        ..reset()
        ..setQuery(category);
      context.go(AppRoutes.explore);
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Light status bar over the navy header band.
      value: SystemUiOverlayStyle.light,
      // Interview or offer since the last visit: a short celebration.
      child: StatusCelebration(
        child: Scaffold(
          body: Stack(
            children: [
              SharkRefresh(
                onRefresh: refresh,
                edgeOffset: MediaQuery.paddingOf(context).top,
                child: CustomScrollView(
                  controller: _scroll,
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: HomeHeader(
                        firstName: user.firstName,
                        initials: user.initials,
                        strongMatches: strongMatches,
                        savedCount: savedCount,
                        appliedCount: ref
                            .watch(applicationsProvider)
                            .where((a) => a.isActive)
                            .length,
                        onSearchTap: () => context.go(AppRoutes.explore),
                        unreadCount: ref.watch(unreadNotificationsProvider),
                        onNotificationsTap: () =>
                            context.push(AppRoutes.notifications),
                        onAvatarTap: () => context.go(AppRoutes.profile),
                        onSavedTap: () => context.go(AppRoutes.saved),
                        onAppliedTap: () =>
                            context.push(AppRoutes.applications),
                      ),
                    ),

                    const SliverToBoxAdapter(child: TrialBanner()),

                    if (!user.hasCv)
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.screenHorizontal,
                          AppSpacing.xl,
                          AppSpacing.screenHorizontal,
                          0,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: FadeInUp(
                            child: CvPromptCard(
                              profileCompletion: user.profileCompletion,
                              onUpload: () => context.push(AppRoutes.cvUpload),
                            ),
                          ),
                        ),
                      ),

                    _sectionHeader(
                      SectionHeader(
                        title: 'Recommended for you',
                        subtitle: 'Ranked by how well they fit your CV',
                        actionLabel: 'See all',
                        onAction: () => context.go(AppRoutes.explore),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.screenHorizontal,
                          0,
                          AppSpacing.screenHorizontal,
                          AppSpacing.sm,
                        ),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: OutlinedButton.icon(
                            onPressed: () => context.push(AppRoutes.quickPicks),
                            icon: const Icon(Icons.style_outlined, size: 18),
                            label: const Text(
                              'Quick picks',
                              overflow: TextOverflow.ellipsis,
                            ),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 40),
                            ),
                          ),
                        ),
                      ),
                    ),
                    AsyncJobSliver(
                      value: recommended,
                      onRetry: refresh,
                      swipeActions: true,
                      intro: _intro,
                      empty: _noMatches,
                    ),

                    _sectionHeader(
                      const SectionHeader(title: 'Browse by category'),
                    ),
                    SliverToBoxAdapter(
                      child: CategoryStrip(
                        categories: MockJobs.categories,
                        onTap: openCategory,
                      ),
                    ),

                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.screenHorizontal,
                        AppSpacing.lg,
                        AppSpacing.screenHorizontal,
                        0,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: JobAlertCard(
                          title: 'Job alert: Flutter jobs',
                          meta: 'Daily  ·  Pakistan & remote  ·  Active',
                          onTap: () => context.push(AppRoutes.jobAlerts),
                        ),
                      ),
                    ),

                    _sectionHeader(
                      SectionHeader(
                        title: 'Recently posted',
                        actionLabel: 'See all',
                        onAction: () {
                          ref
                              .read(exploreControllerProvider.notifier)
                              .setSort(ExploreSort.newest);
                          context.go(AppRoutes.explore);
                        },
                      ),
                    ),
                    AsyncJobSliver(
                      value: recent,
                      onRetry: refresh,
                      swipeActions: true,
                      skeletonCount: 1,
                      empty: _noMatches,
                    ),

                    const SliverToBoxAdapter(
                      child: SizedBox(height: AppSpacing.xxxl),
                    ),
                  ],
                ),
              ),
              // The big header folds into a slim bar as it scrolls away.
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: CollapsedHomeBar(
                  scroll: _scroll,
                  title: '${DateFormatters.greeting()}, ${user.firstName}',
                  onSearchTap: () => context.go(AppRoutes.explore),
                ),
              ),
              Positioned(
                top:
                    MediaQuery.paddingOf(context).top +
                    CollapsedHomeBar.height +
                    AppSpacing.sm,
                left: 0,
                right: 0,
                child: Center(
                  child: NewJobsPill(count: _fresh, onTap: _toTop),
                ),
              ),
              Positioned(
                top: MediaQuery.paddingOf(context).top + AppSpacing.sm,
                left: 0,
                right: 0,
                child: FishSchool(count: _school),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _sectionHeader(Widget child) => SliverPadding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.screenHorizontal,
      AppSpacing.xxl,
      AppSpacing.sm,
      AppSpacing.md,
    ),
    sliver: SliverToBoxAdapter(child: child),
  );
}

const _noMatches = EmptyStateView(
  compact: true,
  icon: Icons.work_outline_rounded,
  title: 'No matches yet',
  message: 'Upload your CV and set your preferences to get recommendations.',
);
