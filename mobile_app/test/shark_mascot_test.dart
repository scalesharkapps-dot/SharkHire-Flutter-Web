import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sharkhire/features/job_search/presentation/widgets/searching_shark.dart';
import 'package:sharkhire/shared/widgets/shark_loader.dart';
import 'package:sharkhire/shared/widgets/shark_mascot/svg_path.dart';

void main() {
  test('path reader handles absolute, relative and repeated commands', () {
    final star = parseSvgPath(
      'M160 32 l2 3.6 4 .6 -2.9 2.8 .7 4 -3.8 -2 -3.8 2 .7 -4 -2.9 -2.8 4 -.6 Z',
    ).getBounds();
    expect(star.left, closeOrEqual(154));
    expect(star.top, closeOrEqual(32));
    expect(star.right, closeOrEqual(166));

    final key = parseSvgPath('M98 122 h22 m-6 0 v6 m-6 -6 v5').getBounds();
    expect(key.left, 98);
    expect(key.right, 120);
    expect(key.bottom, 128);
  });

  testWidgets('every role draws, animates and can be announced', (
    tester,
  ) async {
    for (final role in SharkRole.values) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SharkLoader(role: role, label: 'Loading ${role.name}'),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 1200));
      expect(tester.takeException(), isNull, reason: role.name);
      expect(find.bySemanticsLabel('Loading ${role.name}'), findsWidgets);
    }
  });

  testWidgets('the shark holds still when motion is reduced', (tester) async {
    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: SharkMascot(role: SharkRole.laptop),
        ),
      ),
    );
    // No ticking animation: nothing left to pump.
    expect(tester.hasRunningAnimations, isFalse);
  });

  test('Explore search loader says what is being searched', () {
    expect(SearchingShark.titleFor(), 'Looking for jobs');
    expect(
      SearchingShark.titleFor(city: 'Hyderabad'),
      'Looking for jobs in Hyderabad',
    );
    expect(
      SearchingShark.titleFor(query: 'designer', remote: true),
      'Looking for remote designer jobs',
    );
  });

  testWidgets('Explore search loader shows the detective shark', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: SearchingShark(city: 'Hyderabad')),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.takeException(), isNull);
    expect(find.text('Looking for jobs in Hyderabad'), findsOneWidget);
    expect(find.byType(SharkMascot), findsOneWidget);
  });
}

Matcher closeOrEqual(double v) => closeTo(v, 0.01);
