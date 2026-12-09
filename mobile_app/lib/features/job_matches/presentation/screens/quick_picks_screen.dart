import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/models/job_summary.dart';
import '../../../../shared/widgets/app_surface.dart';
import '../../../../shared/widgets/company_logo.dart';
import '../../../../shared/widgets/match_score_badge.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../job_search/presentation/providers/explore_providers.dart';
import '../../../saved_jobs/presentation/providers/hidden_jobs_provider.dart';
import '../../../saved_jobs/presentation/providers/saved_jobs_provider.dart';

/// Best matches not yet saved or hidden, best first: the Quick picks deck.
final quickPicksProvider = Provider<AsyncValue<List<JobSummary>>>((ref) {
  final saved = ref.watch(savedJobIdsProvider);
  final hidden = ref.watch(hiddenJobIdsProvider);
  return ref.watch(allJobsProvider).whenData((jobs) {
    final left = [
      for (final j in jobs)
        if (!saved.contains(j.id) && !hidden.contains(j.id)) j,
    ]..sort((a, b) => (b.matchScore ?? 0).compareTo(a.matchScore ?? 0));
    return left.take(20).toList();
  });
});

/// Top matches as a deck of cards: swipe right to save, left to skip.
/// The top card flies off with a tilt and a stamp; the next one moves up.
class QuickPicksScreen extends ConsumerStatefulWidget {
  const QuickPicksScreen({super.key});

  @override
  ConsumerState<QuickPicksScreen> createState() => _QuickPicksScreenState();
}

class _QuickPicksScreenState extends ConsumerState<QuickPicksScreen>
    with SingleTickerProviderStateMixin {
  /// The deck as it was when the page opened; saving removes jobs from the
  /// provider, so the deck keeps its own order.
  List<JobSummary>? _deck;
  int _top = 0;
  int _saved = 0;

  Offset _drag = Offset.zero;
  late final AnimationController _fly = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );
  Offset _flyFrom = Offset.zero;
  Offset _flyTo = Offset.zero;

  @override
  void dispose() {
    _fly.dispose();
    super.dispose();
  }

  bool get _still => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  Offset get _offset => _fly.isAnimating
      ? Offset.lerp(_flyFrom, _flyTo, Curves.easeIn.transform(_fly.value))!
      : _drag;

  Future<void> _decide({required bool save}) async {
    final deck = _deck;
    if (deck == null || _top >= deck.length || _fly.isAnimating) return;
    final job = deck[_top];
    final width = MediaQuery.sizeOf(context).width;
    if (!_still) {
      _flyFrom = _drag;
      _flyTo = Offset((save ? 1 : -1) * width * 1.3, _drag.dy + 60);
      await _fly.forward(from: 0);
    }
    if (!mounted) return;
    if (save && !ref.read(savedJobIdsProvider).contains(job.id)) {
      ref.read(savedJobIdsProvider.notifier).toggle(job.id);
      _saved++;
    }
    setState(() {
      _top++;
      _drag = Offset.zero;
      _fly.value = 0;
    });
  }

  void _release(DragEndDetails d, double width) {
    final vx = d.velocity.pixelsPerSecond.dx;
    if (_drag.dx.abs() > width * 0.28 || vx.abs() > 900) {
      _decide(save: (_drag.dx.abs() > width * 0.28 ? _drag.dx : vx) > 0);
    } else {
      setState(() => _drag = Offset.zero);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final picks = ref.watch(quickPicksProvider);
    if (_deck == null && picks.hasValue) _deck = picks.value;
    final deck = _deck;

    return Scaffold(
      appBar: AppBar(title: const Text('Quick picks')),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: deck == null
                ? (picks.hasError
                      ? ErrorStateView(
                          message: 'We couldn\'t load your matches.',
                          onRetry: () => ref.invalidate(allJobsProvider),
                        )
                      : const Center(child: CircularProgressIndicator()))
                : _top >= deck.length
                ? _done(deck.isEmpty)
                : Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenHorizontal,
                      AppSpacing.sm,
                      AppSpacing.screenHorizontal,
                      AppSpacing.xl,
                    ),
                    child: Column(
                      children: [
                        Text(
                          'Swipe right to save, left to skip',
                          style: text.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_top + 1} of ${deck.length}',
                          style: text.labelMedium?.copyWith(
                            color: AppColors.textTertiary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Expanded(child: _stack(deck)),
                        const SizedBox(height: AppSpacing.xl),
                        _buttons(deck[_top]),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _stack(List<JobSummary> deck) {
    return LayoutBuilder(
      builder: (context, box) => AnimatedBuilder(
        animation: _fly,
        builder: (context, _) {
          final o = _offset;
          final pull = (o.dx.abs() / (box.maxWidth * 0.28)).clamp(0.0, 1.0);
          return Stack(
            clipBehavior: Clip.none,
            children: [
              // Up to two cards waiting behind, moving up as the top leaves.
              for (var k = 2; k >= 1; k--)
                if (_top + k < deck.length)
                  Positioned.fill(
                    child: Transform.translate(
                      offset: Offset(0, (k - pull) * 12),
                      child: Transform.scale(
                        scale: 1 - (k - pull) * 0.05,
                        alignment: Alignment.topCenter,
                        child: Opacity(
                          opacity: k == 2 ? 0.6 + 0.4 * pull : 1,
                          child: _PickCard(job: deck[_top + k]),
                        ),
                      ),
                    ),
                  ),
              Positioned.fill(
                child: GestureDetector(
                  onPanUpdate: (d) => setState(() => _drag += d.delta),
                  onPanEnd: (d) => _release(d, box.maxWidth),
                  onTap: () =>
                      context.push(AppRoutes.jobDetails(deck[_top].id)),
                  child: Transform.translate(
                    offset: o,
                    child: Transform.rotate(
                      angle: o.dx / box.maxWidth * 0.35,
                      child: _PickCard(
                        job: deck[_top],
                        stamp: o.dx == 0 ? null : (o.dx > 0 ? 'SAVE' : 'SKIP'),
                        stampStrength: pull,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buttons(JobSummary job) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      _RoundAction(
        icon: Icons.close_rounded,
        tooltip: 'Skip',
        onTap: () => _decide(save: false),
      ),
      const SizedBox(width: AppSpacing.xl),
      _RoundAction(
        icon: Icons.info_outline_rounded,
        tooltip: 'Open job',
        small: true,
        onTap: () => context.push(AppRoutes.jobDetails(job.id)),
      ),
      const SizedBox(width: AppSpacing.xl),
      _RoundAction(
        icon: Icons.bookmark_rounded,
        tooltip: 'Save',
        accent: true,
        onTap: () => _decide(save: true),
      ),
    ],
  );

  Widget _done(bool empty) => Padding(
    padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
    child: EmptyStateView(
      icon: Icons.check_circle_outline_rounded,
      title: empty ? 'No new picks right now' : 'You\'re through your picks',
      message: empty
          ? 'You\'ve saved or hidden all your top matches. New jobs come in every day.'
          : _saved == 0
          ? 'Nothing saved this time. New jobs come in every day.'
          : 'You saved $_saved ${_saved == 1 ? 'job' : 'jobs'}. They\'re waiting in Saved.',
      actionLabel: _saved > 0 ? 'Open Saved' : 'Back to Home',
      onAction: () => context.go(_saved > 0 ? AppRoutes.saved : AppRoutes.home),
    ),
  );
}

class _PickCard extends StatelessWidget {
  const _PickCard({required this.job, this.stamp, this.stampStrength = 0});

  final JobSummary job;
  final String? stamp;
  final double stampStrength;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final score = job.matchScore;
    final save = stamp == 'SAVE';
    final stampColor = save ? AppColors.success : AppColors.textSecondary;
    return AppSurface(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CompanyLogo(name: job.companyName, size: 52),
              const SizedBox(height: AppSpacing.lg),
              Text(
                job.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: text.headlineSmall,
              ),
              const SizedBox(height: 4),
              Text(
                '${job.companyName} · ${job.location}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: text.bodyLarge?.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                [job.workMode.label, ?job.salaryLabel].join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.bodyMedium,
              ),
              const Spacer(),
              if (score != null) FitScoreHeader(score: score),
            ],
          ),
          if (stamp != null && stampStrength > 0)
            Positioned(
              top: 0,
              right: save ? 0 : null,
              left: save ? null : 0,
              child: Opacity(
                opacity: stampStrength,
                child: Transform.rotate(
                  angle: (save ? 1 : -1) * 12 * math.pi / 180,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: stampColor, width: 2.5),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      stamp!,
                      style: TextStyle(
                        fontFamily: AppFonts.label,
                        fontWeight: FontWeight.w600,
                        fontSize: 18,
                        letterSpacing: 1,
                        color: stampColor,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RoundAction extends StatelessWidget {
  const _RoundAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.accent = false,
    this.small = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool accent;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final size = small ? 48.0 : 60.0;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: accent ? AppColors.ink : AppColors.surface,
        shape: CircleBorder(
          side: accent
              ? BorderSide.none
              : BorderSide(color: AppColors.borderStrong),
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox.square(
            dimension: size,
            child: Icon(
              icon,
              size: small ? 20 : 26,
              color: accent ? AppColors.onInk : AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
