import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/feedback.dart';
import '../../../saved_jobs/presentation/providers/saved_jobs_provider.dart';
import '../providers/application_links.dart';
import 'application_quota_widgets.dart';
import '../../../../shared/widgets/sea_sheet.dart';

/// "at 3:40 PM" / "tomorrow at 9:05 AM" for when links come back.
String resetLabel(BuildContext context, DateTime at, {DateTime? now}) {
  final today = now ?? DateTime.now();
  final time = MaterialLocalizations.of(
    context,
  ).formatTimeOfDay(TimeOfDay.fromDateTime(at));
  final sameDay =
      at.year == today.year && at.month == today.month && at.day == today.day;
  return sameDay ? 'at $time' : 'tomorrow at $time';
}

/// "3 of 5 application links left today" above the employer-site button.
/// Shown to Free users only: Pro is unlimited.
class LinkUsageLine extends StatelessWidget {
  const LinkUsageLine({super.key, required this.usage});

  final ApplicationLinkUsage usage;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final limit = usage.limit ?? 0;
    final left = usage.remaining ?? (limit - usage.used).clamp(0, limit);
    final reset = usage.resetAt;
    final noun = left == 1 ? 'link' : 'links';
    return Row(
      children: [
        Expanded(
          // The number ticks over when a link is opened.
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            transitionBuilder: (child, a) => FadeTransition(
              opacity: a,
              child: SlideTransition(
                position: Tween(
                  begin: const Offset(0, 0.3),
                  end: Offset.zero,
                ).animate(a),
                child: child,
              ),
            ),
            layoutBuilder: (current, previous) => Stack(
              alignment: Alignment.centerLeft,
              children: [...previous, ?current],
            ),
            child: KeyedSubtree(
              key: ValueKey('${usage.remaining}-${usage.isUsedUp}'),
              child: Text.rich(
                TextSpan(
                  children: usage.isUsedUp
                      ? [
                          TextSpan(
                            text: 'Daily limit reached',
                            style: TextStyle(
                              color: AppColors.ink,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (reset != null)
                            TextSpan(
                              text: ' · more ${resetLabel(context, reset)}',
                            ),
                        ]
                      : [
                          TextSpan(
                            text: '$left of $limit',
                            style: TextStyle(
                              color: AppColors.ink,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          TextSpan(text: ' application $noun left today'),
                        ],
                ),
                style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
              ),
            ),
          ),
        ),
        if (limit > 0 && limit <= 10) ...[
          const SizedBox(width: AppSpacing.sm),
          QuotaBars(used: usage.used.clamp(0, limit), limit: limit),
        ],
      ],
    );
  }
}

/// The sheet shown when the backend refuses a link because today's Free
/// allowance is used. Shows the backend's own message.
Future<void> showLinkLimitSheet(
  BuildContext context, {
  required DailyApplicationLimitReached reason,
  required String jobId,
}) => showSeaSheet<void>(
  context: context,
  useRootNavigator: true,
  useSafeArea: true,
  isScrollControlled: true,
  builder: (_) => _LinkLimitSheet(reason: reason, jobId: jobId),
);

class _LinkLimitSheet extends ConsumerWidget {
  const _LinkLimitSheet({required this.reason, required this.jobId});

  final DailyApplicationLimitReached reason;
  final String jobId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final usage = reason.usage;
    final limit = usage.limit;
    final reset = usage.resetAt;
    final saved = ref.watch(
      savedJobIdsProvider.select((s) => s.contains(jobId)),
    );

    void seePro() {
      Navigator.of(context).pop();
      context.push(AppRoutes.pro);
    }

    void save() {
      Navigator.of(context).pop();
      if (saved) return;
      ref.read(savedJobIdsProvider.notifier).toggle(jobId);
      AppFeedback.show(context, 'Saved. You can apply later from Saved.');
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.sm,
        AppSpacing.screenHorizontal,
        AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (limit != null && limit > 0 && limit <= 10) ...[
            QuotaBars(used: limit, limit: limit, barWidth: 34, barHeight: 7),
            const SizedBox(height: AppSpacing.lg),
          ],
          Semantics(
            header: true,
            child: Text(
              limit == null
                  ? 'You\'ve used today\'s application links'
                  : 'You\'ve used today\'s $limit application links',
              style: text.headlineSmall,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            reason.message,
            style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          if (reset != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              'You can open more links ${resetLabel(context, reset)}.',
              style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: seePro,
              child: const Text('See Pro for unlimited links'),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: save,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.textSecondary,
              ),
              child: Text(saved ? 'Close' : 'Save this job for later'),
            ),
          ),
        ],
      ),
    );
  }
}
