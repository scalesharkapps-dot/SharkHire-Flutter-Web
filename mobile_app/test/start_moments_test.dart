import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sharkhire/core/storage/device_prefs.dart';
import 'package:sharkhire/features/authentication/presentation/widgets/auth_moments.dart';
import 'package:sharkhire/features/authentication/presentation/widgets/welcome_moments.dart';
import 'package:sharkhire/features/job_search/data/mock_jobs.dart';
import 'package:sharkhire/features/job_search/presentation/providers/explore_providers.dart';
import 'package:sharkhire/features/resume/presentation/widgets/cv_dive_moment.dart';
import 'package:sharkhire/shared/widgets/focus_fin.dart';
import 'package:sharkhire/shared/widgets/shark_fin.dart';
import 'package:sharkhire/shared/widgets/form_fields.dart';
import 'package:sharkhire/shared/widgets/shark_loader.dart';
import 'package:sharkhire/shared/widgets/surface_in.dart';

import 'helpers.dart';

Widget _app(Widget child, {List<Override> overrides = const []}) =>
    ProviderScope(
      overrides: [
        devicePrefsProvider.overrideWithValue(MemoryDevicePrefs()),
        ...overrides,
      ],
      child: MaterialApp(home: Scaffold(body: child)),
    );

void main() {
  testWidgets('the shark covers its eyes while the password has focus', (
    tester,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await tester.pumpWidget(
      _app(
        Column(
          children: [
            ShyShark(passwordFocus: focus),
            PasswordField(
              controller: TextEditingController(),
              focusNode: focus,
            ),
          ],
        ),
      ),
    );
    SharkRole role() =>
        tester.widget<SharkMascot>(find.byType(SharkMascot).last).role;
    expect(role(), SharkRole.swimming);

    focus.requestFocus();
    await tester.pumpAndSettle();
    expect(role(), SharkRole.shy);
    expect(find.byType(FocusFin), findsOneWidget);

    focus.unfocus();
    await tester.pumpAndSettle();
    expect(role(), SharkRole.swimming);
  });

  testWidgets('a wrong password shakes the field once', (tester) async {
    Widget field(int failures) =>
        _app(ShakeOnChange(trigger: failures, child: const Text('Password')));
    await tester.pumpWidget(field(0));
    await tester.pumpWidget(field(1));
    await tester.pump(const Duration(milliseconds: 60));
    final moved = tester.getTopLeft(find.text('Password')).dx;
    await tester.pumpAndSettle();
    final still = tester.getTopLeft(find.text('Password')).dx;
    expect(moved, isNot(still));
  });

  testWidgets('a busy button turns round with a circling fin', (tester) async {
    await tester.pumpWidget(
      _app(LoadingButton(label: 'Log in', loading: true, onPressed: () {})),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(SharkFin), findsOneWidget);
    expect(find.bySemanticsLabel('Log in, in progress'), findsOneWidget);
  });

  testWidgets('welcome picture ranks example jobs and lights the sources', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(const Column(children: [RankedJobsPreview(), JobSourcesLine()])),
    );
    // Both wait a moment before playing.
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('92%'), findsOneWidget);
    expect(find.textContaining('LinkedIn'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('Jobs from LinkedIn, Indeed')),
      findsOneWidget,
    );
  });

  testWidgets('the CV dive counts the jobs ranked for it', (tester) async {
    usePhone(tester);
    final jobs = MockJobs.all().take(7).toList();
    await tester.pumpWidget(
      _app(
        const CvDiveMoment(),
        overrides: [allJobsProvider.overrideWith((ref) async => jobs)],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Your CV is in'), findsOneWidget);
    expect(find.text('7'), findsOneWidget);
    expect(find.text('jobs ranked for you'), findsOneWidget);
    expect(find.text('See my jobs'), findsOneWidget);
  });

  testWidgets('cards surface and settle', (tester) async {
    await tester.pumpWidget(
      _app(
        const SurfaceIn(
          delay: Duration(milliseconds: 150),
          child: Text('Flutter Developer'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Flutter Developer'), findsOneWidget);
  });
}
