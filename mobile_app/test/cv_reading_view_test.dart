import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sharkhire/core/theme/app_theme.dart';
import 'package:sharkhire/features/resume/data/models/resume_models.dart';
import 'package:sharkhire/features/resume/presentation/widgets/cv_reading_view.dart';

Widget _wrap(Widget child) => MaterialApp(
  theme: AppTheme.light,
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

void main() {
  test('found items come from the real parsed CV, in reading order', () {
    const p = ParsedProfile(
      fullName: 'Ayesha Khan',
      location: 'Lahore, Pakistan',
      experience: [
        ExperienceEntry(
          jobTitle: 'Flutter Developer',
          organization: 'Indus Ledger',
          period: '2022 to now',
        ),
      ],
      education: [
        EducationEntry(
          qualification: 'BS Computer Science',
          institution: 'FAST',
        ),
      ],
      skills: ['Flutter', 'Dart'],
    );
    final items = cvFoundItems(p);
    expect(items.map((i) => i.label), [
      'Name',
      'City',
      'Experience',
      'Education',
      'Skills',
    ]);
    expect(items[2].value, 'Flutter Developer · Indus Ledger · 2022 to now');
    expect(items.last.chips, ['Flutter', 'Dart']);
  });

  test('empty fields are left out; long skill lists are summed up', () {
    final items = cvFoundItems(
      ParsedProfile(
        fullName: 'A',
        skills: [for (var i = 0; i < 13; i++) 'S$i'],
      ),
    );
    expect(items.map((i) => i.label), ['Name', 'Skills']);
    expect(items.last.chips.last, '+3');
  });

  testWidgets('walks through the CV sections while reading', (tester) async {
    await tester.pumpWidget(
      _wrap(const CvReadingView(stage: CvProcessingStage.uploading)),
    );
    expect(find.text('Uploading your CV'), findsOneWidget);

    await tester.pumpWidget(
      _wrap(const CvReadingView(stage: CvProcessingStage.extracting)),
    );
    expect(find.text('Reading your details'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1250));
    expect(find.text('Reading your experience'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1250));
    expect(find.text('Reading your education'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1250));
    expect(find.text('Finding your skills'), findsOneWidget);

    await tester.pumpWidget(
      _wrap(const CvReadingView(stage: CvProcessingStage.matching)),
    );
    expect(find.text('Finding matching jobs'), findsOneWidget);
    expect(find.text('96%'), findsOneWidget);
  });

  testWidgets('shows what was found when done', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const CvReadingView(
          stage: CvProcessingStage.done,
          found: [
            CvFoundItem('ID', 'Name', 'Ayesha Khan'),
            CvFoundItem('SK', 'Skills', '', chips: ['Flutter', 'Dart']),
          ],
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Your CV is ready'), findsOneWidget);
    expect(find.text('Found in your CV'), findsOneWidget);
    expect(find.text('Ayesha Khan'), findsOneWidget);
    expect(find.text('Flutter'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);
  });
}
