import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';

/// Shown when a Free user reaches a Pro-only feature, or when the backend
/// answers 403 PRO_FEATURE_REQUIRED. "See Pro" opens the Pro screen; the
/// dialog never grants anything itself.
Future<void> showProRequiredDialog(
  BuildContext context, {
  required String title,
  required String message,
  IconData icon = Icons.workspace_premium_outlined,
  String dismissLabel = 'Maybe later',
  String upgradeLabel = 'See Pro',
}) {
  return showDialog<void>(
    context: context,
    useRootNavigator: true,
    builder: (dialog) {
      final text = Theme.of(dialog).textTheme;
      return AlertDialog(
        icon: Icon(icon, color: AppColors.teal, size: 32),
        title: Text(title),
        content: Text(
          message,
          style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(),
            child: Text(dismissLabel),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(dialog).pop();
              context.push(AppRoutes.pro);
            },
            child: Text(upgradeLabel),
          ),
        ],
      );
    },
  );
}

/// "Unlock Remote Job Opportunities!": shown when a Free user taps the
/// Remote filter, or when the backend refuses a remote search or job.
Future<void> showRemoteProDialog(BuildContext context) => showProRequiredDialog(
  context,
  icon: Icons.public_rounded,
  title: 'Unlock Remote Job Opportunities!',
  message:
      'Remote job search is exclusively available to Pro members. '
      'Upgrade to Pro to explore remote opportunities from around the world.',
  dismissLabel: 'Maybe Later',
  upgradeLabel: 'Upgrade to Pro',
);
