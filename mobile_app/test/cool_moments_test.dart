import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sharkhire/core/storage/device_prefs.dart';
import 'package:sharkhire/features/applications/presentation/widgets/status_celebration.dart';
import 'package:sharkhire/features/job_matches/presentation/screens/quick_picks_screen.dart';
import 'package:sharkhire/features/job_search/data/mock_jobs.dart';
import 'package:sharkhire/features/job_search/presentation/providers/explore_providers.dart';
import 'package:sharkhire/features/saved_jobs/presentation/providers/saved_jobs_provider.dart';
import 'package:sharkhire/features/home/presentation/widgets/fish_school.dart';
import 'package:sharkhire/features/job_search/presentation/widgets/close_matches.dart';
import 'package:sharkhire/shared/widgets/bold_kit.dart';
import 'package:sharkhire/shared/widgets/count_up_text.dart';
import 'package:sharkhire/shared/widgets/form_fields.dart';
import 'package:sharkhire/shared/widgets/profile_tank.dart';
import 'package:sharkhire/shared/widgets/rolling_hint.dart';
import 'package:sharkhire/shared/widgets/water_switch.dart';
import 'package:sharkhire/shared/widgets/wave_steps.dart';

import 'helpers.dart';

Widget _app(
  Widget child, {
  List<Override> overrides = const [],
  DevicePrefs? prefs,
}) => ProviderScope(
  overrides: [
    devicePrefsProvider.overrideWithValue(prefs ?? MemoryDevicePrefs()),
    ...overrides,
  ],
  child: MaterialApp(home: Scaffold(body: child)),
);

void main() {
  testWidgets('the number rolls up and settles as plain text', (tester) async {
    await tester.pumpWidget(
      _app(const Center(child: RollingNumber(value: 87))),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('87'), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text('87'), findsOneWidget);
  });

  testWidgets('the headline rises line by line and keeps its label', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const BoldHeadline(
          spans: [('Find\nwork that ', false), ('fits', true)],
          semanticsLabel: 'Find work that fits',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('FIND'), findsOneWidget);
    expect(find.text('WORK THAT FITS'), findsOneWidget);
    expect(find.bySemanticsLabel('Find work that fits'), findsOneWidget);
  });

  testWidgets('a finished button turns into a tick with its label', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        LoadingButton(
          label: 'Submit application',
          onPressed: () {},
          done: true,
          doneLabel: 'Sent',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Sent'), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
  });

  testWidgets('the search hint rolls through examples', (tester) async {
    await tester.pumpWidget(
      _app(const RollingHint(hints: RollingHint.jobExamples)),
    );
    expect(find.text(RollingHint.jobExamples[0]), findsOneWidget);
    await tester.pump(RollingHint.every);
    await tester.pumpAndSettle();
    expect(find.text(RollingHint.jobExamples[1]), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('quick picks: saving the top card saves the job', (tester) async {
    usePhone(tester);
    final jobs = MockJobs.all().take(5).toList();
    late WidgetRef ref;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          devicePrefsProvider.overrideWithValue(MemoryDevicePrefs()),
          allJobsProvider.overrideWith((ref) async => jobs),
        ],
        child: MaterialApp(
          home: Consumer(
            builder: (context, r, _) {
              ref = r;
              return const QuickPicksScreen();
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Swipe right to save, left to skip'), findsOneWidget);
    final top = ref.read(quickPicksProvider).value!.first;
    expect(find.text(top.title), findsWidgets);

    await tester.tap(find.byTooltip('Save'));
    await tester.pumpAndSettle();
    expect(ref.read(savedJobIdsProvider), contains(top.id));
    expect(find.textContaining('2 of'), findsOneWidget);
  });

  testWidgets('an interview since the last visit is celebrated once', (
    tester,
  ) async {
    usePhone(tester);
    final prefs = MemoryDevicePrefs();
    // Last time, the demo interview (app-4) was only shortlisted.
    await prefs.write(
      StatusCelebration.prefsKey,
      jsonEncode({'app-4': 'shortlisted'}),
    );
    await tester.pumpWidget(
      _app(const StatusCelebration(child: SizedBox()), prefs: prefs),
    );
    await tester.pumpAndSettle();
    expect(find.text('You have an interview'), findsOneWidget);

    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('You have an interview'), findsNothing);
    final seen =
        jsonDecode((await prefs.read(StatusCelebration.prefsKey))!) as Map;
    expect(seen['app-4'], 'interview');
  });

  testWidgets('the first visit only remembers, without a celebration', (
    tester,
  ) async {
    final prefs = MemoryDevicePrefs();
    await tester.pumpWidget(
      _app(const StatusCelebration(child: SizedBox()), prefs: prefs),
    );
    await tester.pumpAndSettle();
    expect(find.text('You have an interview'), findsNothing);
    expect(await prefs.read(StatusCelebration.prefsKey), isNotNull);
  });

  testWidgets('the profile tank fills to its percent', (tester) async {
    await tester.pumpWidget(_app(const ProfileTank(value: 0.8)));
    await tester.pumpAndSettle();
    expect(find.text('80%'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Profile 80 percent complete'),
      findsOneWidget,
    );
  });

  testWidgets('the water switch turns on and off', (tester) async {
    var on = false;
    await tester.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, set) => WaterSwitch(
            value: on,
            semanticLabel: 'Alerts',
            onChanged: (v) => set(() => on = v),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(WaterSwitch));
    await tester.pumpAndSettle();
    expect(on, isTrue);
    await tester.tap(find.byType(WaterSwitch));
    await tester.pumpAndSettle();
    expect(on, isFalse);
  });

  testWidgets('the fin rides the wave to the current step', (tester) async {
    await tester.pumpWidget(
      _app(
        const Padding(
          padding: EdgeInsets.all(16),
          child: WaveSteps(
            labels: ['Preferences', 'CV', 'Your jobs'],
            current: 1,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Step 2: CV'), findsOneWidget);
  });

  testWidgets('a school of fish brings the count of new matches', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const FishSchool(count: 3)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('3 new matches today'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  test('close matches: same kind of job first, then the same city', () {
    final jobs = MockJobs.all();
    final flutter = closeMatches(jobs, query: 'Flutter Oslo');
    expect(flutter, isNotEmpty);
    expect(flutter.first.title.toLowerCase(), contains('flutter'));
    expect(closeMatches(jobs, query: 'zzzz'), isEmpty);
  });
}
