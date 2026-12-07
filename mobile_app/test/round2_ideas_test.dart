import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sharkhire/core/storage/device_prefs.dart';
import 'package:sharkhire/features/applications/presentation/providers/weekly_goal_provider.dart';
import 'package:sharkhire/features/home/presentation/widgets/new_jobs_pill.dart';
import 'package:sharkhire/features/job_details/presentation/widgets/skills_match.dart';
import 'package:sharkhire/features/job_search/data/mock_jobs.dart';
import 'package:sharkhire/features/saved_jobs/presentation/providers/hidden_jobs_provider.dart';
import 'package:sharkhire/features/saved_jobs/presentation/screens/compare_jobs_screen.dart';
import 'package:sharkhire/shared/widgets/end_of_list.dart';
import 'package:sharkhire/shared/widgets/sonar_ping.dart';

Widget _app(Widget child, {List<Override> overrides = const []}) =>
    ProviderScope(
      overrides: [
        devicePrefsProvider.overrideWithValue(MemoryDevicePrefs()),
        ...overrides,
      ],
      child: MaterialApp(home: Scaffold(body: child)),
    );

void main() {
  test('the week starts on Monday', () {
    expect(startOfWeek(DateTime(2026, 12, 10, 15)), DateTime(2026, 12, 7));
    expect(startOfWeek(DateTime(2026, 12, 7, 0, 5)), DateTime(2026, 12, 7));
    expect(startOfWeek(DateTime(2026, 12, 13, 23)), DateTime(2026, 12, 7));
  });

  test('hidden jobs and the weekly goal are kept on the device', () async {
    final prefs = MemoryDevicePrefs();
    final c = ProviderContainer(
      overrides: [devicePrefsProvider.overrideWithValue(prefs)],
    );
    c.read(hiddenJobIdsProvider.notifier).hide('a');
    c.read(hiddenJobIdsProvider.notifier).hide('b');
    c.read(hiddenJobIdsProvider.notifier).unhide('a');
    c.read(weeklyGoalProvider.notifier).set(10);
    expect(c.read(hiddenJobIdsProvider), {'b'});
    c.dispose();

    // A new start reads them back.
    final again = ProviderContainer(
      overrides: [devicePrefsProvider.overrideWithValue(prefs)],
    );
    again.read(hiddenJobIdsProvider);
    again.read(weeklyGoalProvider);
    await Future<void>.delayed(Duration.zero);
    expect(again.read(hiddenJobIdsProvider), {'b'});
    expect(again.read(weeklyGoalProvider), 10);
    again.dispose();
  });

  testWidgets('skills fill in and the gap gets a tip', (tester) async {
    await tester.pumpWidget(
      _app(
        const SkillsMatch(
          skills: ['Flutter', 'Dart', 'Kotlin'],
          mySkills: {'flutter', 'dart'},
          hasCv: true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('You have 2 of 3 skills'), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsNWidgets(2));
    expect(find.textContaining('If you know Kotlin'), findsOneWidget);
  });

  testWidgets('sonar, end of list and the new jobs pill settle', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const Column(
          children: [
            SonarPing(child: Text('86%')),
            EndOfList(count: 48),
            NewJobsPill(count: 3, onTap: _noop),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('86%'), findsOneWidget);
    expect(find.text("You've seen all 48 jobs"), findsOneWidget);
    expect(find.text('3 new jobs'), findsOneWidget);
  });

  testWidgets('two jobs side by side', (tester) async {
    final jobs = MockJobs.all();
    await tester.pumpWidget(_app(CompareJobsScreen(a: jobs[0], b: jobs[1])));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Compare jobs'), findsOneWidget);
    expect(find.text(jobs[0].title), findsWidgets);
    expect(find.text(jobs[1].title), findsWidgets);
    for (final label in ['Fit', 'Your skills', 'Salary', 'Place', 'Posted']) {
      expect(find.text(label), findsOneWidget);
    }
  });
}

void _noop() {}
