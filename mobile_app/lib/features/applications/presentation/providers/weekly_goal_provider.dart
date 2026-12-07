import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/storage/device_prefs.dart';
import 'applications_provider.dart';

/// How many jobs the seeker wants to apply to each week (kept on this
/// device). No streaks: the count simply starts again on Monday.
class WeeklyGoalNotifier extends Notifier<int> {
  static const _key = 'weekly_goal';
  static const choices = [3, 5, 10, 15];
  static const fallback = 5;

  @override
  int build() {
    _load();
    return fallback;
  }

  Future<void> _load() async {
    final v = int.tryParse(
      await ref.read(devicePrefsProvider).read(_key) ?? '',
    );
    if (v != null && v > 0 && ref.mounted) state = v;
  }

  void set(int goal) {
    state = goal;
    ref.read(devicePrefsProvider).write(_key, '$goal');
  }
}

final weeklyGoalProvider = NotifierProvider<WeeklyGoalNotifier, int>(
  WeeklyGoalNotifier.new,
);

/// Monday 00:00 of the week [now] is in (local time).
DateTime startOfWeek(DateTime now) {
  final day = DateTime(now.year, now.month, now.day);
  return day.subtract(Duration(days: day.weekday - DateTime.monday));
}

/// In-app applications sent since Monday.
final appliedThisWeekProvider = Provider<int>((ref) {
  final from = startOfWeek(DateTime.now());
  return ref
      .watch(applicationsProvider)
      .where((a) => !a.submittedAt.isBefore(from))
      .length;
});
