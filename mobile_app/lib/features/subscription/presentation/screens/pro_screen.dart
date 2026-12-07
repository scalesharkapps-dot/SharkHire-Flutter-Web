import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_config.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_surface.dart';
import '../../../../shared/widgets/fade_in_up.dart';
import '../../../../shared/widgets/shark_refresh.dart';
import '../../../authentication/presentation/providers/session_provider.dart';
import '../providers/application_links.dart';
import '../providers/pro_access.dart';
import '../providers/subscription_providers.dart';
import '../widgets/application_link_widgets.dart';
import '../widgets/pro_badge.dart';
import '../widgets/pro_test_access_card.dart';

/// SharkHire Pro: the user's plan as the backend reports it, today's
/// application links, what Pro adds, and the way to upgrade.
///
/// Nothing here grants Pro. The plan shown is always the backend's
/// `GET /subscriptions/status` answer; payments open only when
/// `SUBSCRIPTIONS_ENABLED` is on.
class ProScreen extends ConsumerWidget {
  const ProScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final signedIn = ref.watch(sessionProvider.select(subscriberOf)) != null;

    Future<void> refresh() async {
      ref.invalidate(proDetailsProvider);
      ref.invalidate(applicationLinkUsageProvider);
      ref.invalidate(proTestAccessProvider);
      try {
        await ref.read(proDetailsProvider.future);
      } catch (_) {
        // The status card shows the error.
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('SharkHire Pro')),
      body: SharkRefresh(
        onRefresh: refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            AppSpacing.lg,
            AppSpacing.screenHorizontal,
            AppSpacing.xxxl,
          ),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (signedIn && ApiConfig.isConfigured) ...[
                      _StatusCard(onRetry: refresh),
                      const SizedBox(height: AppSpacing.md),
                      const _LinksCard(),
                      const SizedBox(height: AppSpacing.xxl),
                    ],
                    Text('What Pro adds', style: text.titleMedium),
                    const SizedBox(height: AppSpacing.md),
                    const _Benefit(
                      icon: Icons.public_rounded,
                      title: 'Remote jobs',
                      body:
                          'Search and open remote roles from employers around '
                          'the world.',
                    ),
                    const _Benefit(
                      icon: Icons.open_in_new_rounded,
                      title: 'Unlimited application links',
                      body:
                          'Open as many employer application pages as you '
                          'need. Free includes a daily allowance.',
                    ),
                    const _Benefit(
                      icon: Icons.travel_explore_rounded,
                      title: 'Worldwide search',
                      body:
                          'Look for jobs in Pakistan and in other countries, '
                          'page after page.',
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Text('Free and Pro', style: text.titleMedium),
                    const SizedBox(height: AppSpacing.md),
                    const _Comparison(),
                    const SizedBox(height: AppSpacing.xxl),
                    const _UpgradeAction(),
                    if (signedIn && ApiConfig.isConfigured) ...[
                      const SizedBox(height: AppSpacing.xxl),
                      const ProTestAccessCard(),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _date(BuildContext context, DateTime d) =>
    MaterialLocalizations.of(context).formatMediumDate(d);

class _StatusCard extends ConsumerWidget {
  const _StatusCard({required this.onRetry});

  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final details = ref.watch(proDetailsProvider);
    final muted = text.bodyMedium?.copyWith(color: AppColors.textSecondary);

    if (details.isLoading && !details.hasValue) {
      return AppSurface(
        child: Row(
          children: [
            const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: AppSpacing.md),
            Text('Checking your plan', style: muted),
          ],
        ),
      );
    }

    final status = details.value;
    if (details.hasError || status == null) {
      return AppSurface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('We couldn\'t check your plan', style: text.titleSmall),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Check your connection and try again. Pro features still '
              'work if your plan includes them.',
              style: muted,
            ),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      );
    }

    final end = status.currentPeriodEnd;
    final lines = <String>[
      if (status.isPro)
        switch (status.source) {
          ProSource.subscription => 'Through your subscription',
          ProSource.testAccess => 'Test access from the SharkHire team',
          ProSource.staff => 'SharkHire team account',
          null => 'Active on your account',
        }
      else if (status.subscriptionEnded)
        'Your Pro access has ended'
      else
        'Jobs in Pakistan and worldwide, with a daily allowance of '
            'application links',
      if (status.isPro && end != null)
        status.willRenew == false
            ? 'Ends on ${_date(context, end)}'
            : 'Renews on ${_date(context, end)}',
      if (status.hasBillingIssue)
        'There\'s a problem with your payment. Update it in your store '
            'account to keep Pro.',
    ];

    // When the plan changes (Free to Pro, or Pro ending) the card turns
    // over to the new plan.
    return PlanFlip(
      isPro: status.isPro,
      child: AppSurface(
        key: ValueKey(status.isPro),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    status.isPro ? 'You\'re on Pro' : 'You\'re on Free',
                    style: text.titleMedium,
                  ),
                ),
                ProStatusBadge(isPro: status.isPro),
              ],
            ),
            for (final (i, line) in lines.indexed) ...[
              const SizedBox(height: AppSpacing.xs),
              // Lines arrive one after another after the card turns.
              FadeInUp(
                delay: Duration(milliseconds: 120 * i),
                child: Text(line, style: muted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Turns [child] over like a card when [isPro] changes. Shows the new
/// plan straight away when motion is reduced.
class PlanFlip extends StatelessWidget {
  const PlanFlip({super.key, required this.isPro, required this.child});

  final bool isPro;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return child;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 600),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (current, previous) =>
          Stack(children: [...previous, ?current]),
      transitionBuilder: (child, animation) {
        final incoming = child.key == ValueKey(isPro);
        return AnimatedBuilder(
          animation: animation,
          child: child,
          builder: (context, child) {
            // Old face turns away during the first half, new face turns in
            // during the second half.
            final t = animation.value;
            final visible = incoming ? t >= 0.5 : t > 0.5;
            final angle = (1 - t) * math.pi * (incoming ? 1 : -1);
            return Opacity(
              opacity: visible ? 1 : 0,
              child: Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.0015)
                  ..rotateY(visible ? angle : 0),
                child: child,
              ),
            );
          },
        );
      },
      child: child,
    );
  }
}

class _LinksCard extends ConsumerWidget {
  const _LinksCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final usage = ref.watch(applicationLinkUsageProvider).value;
    if (usage == null) return const SizedBox.shrink();
    return AppSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Application links today', style: text.titleSmall),
          const SizedBox(height: AppSpacing.sm),
          if (usage.unlimited)
            Text(
              'Unlimited on Pro',
              style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
            )
          else
            LinkUsageLine(usage: usage),
        ],
      ),
    );
  }
}

class _Benefit extends StatelessWidget {
  const _Benefit({required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.teal),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: text.titleSmall),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  body,
                  style: text.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Comparison extends StatelessWidget {
  const _Comparison();

  static const _rows = [
    ('Jobs in Pakistan', 'Yes', 'Yes'),
    ('Jobs in other countries', 'Yes', 'Yes'),
    ('Remote jobs', 'No', 'Yes'),
    ('Application links', '5 a day', 'Unlimited'),
  ];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final head = text.labelLarge?.copyWith(color: AppColors.textSecondary);
    Widget cell(String s, {TextStyle? style, bool end = true}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Text(
        s,
        textAlign: end ? TextAlign.end : TextAlign.start,
        style: style ?? text.bodyMedium,
      ),
    );
    return AppSurface(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xs,
      ),
      child: Table(
        columnWidths: const {
          0: FlexColumnWidth(2.2),
          1: FlexColumnWidth(),
          2: FlexColumnWidth(),
        },
        border: TableBorder(
          horizontalInside: BorderSide(color: AppColors.border),
        ),
        children: [
          TableRow(
            children: [
              cell('', end: false),
              cell('Free', style: head),
              cell('Pro', style: head?.copyWith(color: AppColors.teal)),
            ],
          ),
          for (final (label, free, pro) in _rows)
            TableRow(
              children: [
                cell(label, end: false),
                cell(
                  free,
                  style: text.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                cell(
                  pro,
                  style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Upgrade opens the store paywall only when payments are switched on.
/// Until then it says so plainly; nothing pretends to sell Pro.
class _UpgradeAction extends ConsumerWidget {
  const _UpgradeAction();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final isPro = ref.watch(proDetailsProvider).value?.isPro ?? false;
    final payments = ref.watch(subscriptionsEnabledProvider);

    if (isPro) {
      return payments
          ? OutlinedButton(
              onPressed: () => context.push(AppRoutes.subscription),
              child: const Text('Manage subscription'),
            )
          : const SizedBox.shrink();
    }
    if (payments) {
      return FilledButton(
        onPressed: () => context.push(AppRoutes.subscription),
        child: const Text('Upgrade to Pro'),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const FilledButton(
          onPressed: null,
          child: Text('Upgrade available soon'),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Pro payments aren\'t open yet. Your plan changes only when '
          'SharkHire confirms it, and this page shows it straight away.',
          textAlign: TextAlign.center,
          style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}
