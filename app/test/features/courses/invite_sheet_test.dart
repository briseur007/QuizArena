import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quiz_arena/core/config/app_config.dart';
import 'package:quiz_arena/features/courses/domain/entities/course.dart';
import 'package:quiz_arena/features/courses/presentation/bloc/courses_bloc.dart';
import 'package:quiz_arena/features/courses/presentation/widgets/invite_sheet.dart';

class MockCoursesBloc extends MockBloc<CoursesEvent, CoursesState> implements CoursesBloc {}

void main() {
  const course = Course(
    id: 'c1',
    name: 'Développement mobile',
    level: 'L3',
    teacherName: 'Dr Nikiema',
    studentCount: 32,
    quizCount: 3,
    code: 'MOBL3A',
  );

  testWidgets('« Copier le lien » copie le lien seul, sans texte autour', (tester) async {
    final bloc = MockCoursesBloc();
    whenListen(
      bloc,
      const Stream<CoursesState>.empty(),
      initialState: const CoursesState(status: CoursesStatus.success, courses: [course]),
    );

    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<CoursesBloc>.value(
          value: bloc,
          child: Builder(
            builder: (context) => Scaffold(
              body: TextButton(onPressed: () => showInviteSheet(context, 'c1'), child: const Text('Ouvrir')),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Ouvrir'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Copier le lien'));
    await tester.pump();
    expect(copied, '${AppConfig.apiUrl}/join/MOBL3A');

    await tester.tap(find.text('Copier le code'));
    await tester.pump();
    expect(copied, 'MOBL3A');
  });
}
