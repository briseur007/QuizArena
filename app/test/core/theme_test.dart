import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quiz_arena/app.dart';
import 'package:quiz_arena/core/theme/app_colors.dart';
import 'package:quiz_arena/core/theme/theme_cubit.dart';
import 'package:quiz_arena/core/widgets/theme_toggle_button.dart';
import 'package:quiz_arena/features/auth/presentation/pages/profile_page.dart';

class MockThemeStorage extends Mock implements ThemeStorage {}

void main() {
  late MockThemeStorage storage;

  setUpAll(() => registerFallbackValue(ThemeMode.system));
  setUp(() {
    storage = MockThemeStorage();
    when(() => storage.write(any())).thenAnswer((_) async {});
  });
  tearDown(() => AppColors.use(AppPalette.light));

  group('ThemeCubit', () {
    blocTest<ThemeCubit, ThemeMode>(
      'au démarrage : le thème enregistré',
      setUp: () => when(() => storage.read()).thenAnswer((_) async => ThemeMode.dark),
      build: () => ThemeCubit(storage),
      act: (c) => c.load(),
      expect: () => [ThemeMode.dark],
    );

    blocTest<ThemeCubit, ThemeMode>(
      'choisir un thème : appliqué et enregistré sur l’appareil',
      build: () => ThemeCubit(storage),
      act: (c) => c.select(ThemeMode.light),
      expect: () => [ThemeMode.light],
      verify: (_) => verify(() => storage.write(ThemeMode.light)).called(1),
    );
  });

  group('paletteFor', () {
    test('clair / sombre forcés, ou thème du téléphone en « Auto »', () {
      expect(paletteFor(ThemeMode.light, Brightness.dark), AppPalette.light);
      expect(paletteFor(ThemeMode.dark, Brightness.light), AppPalette.dark);
      expect(paletteFor(ThemeMode.system, Brightness.dark), AppPalette.dark);
      expect(paletteFor(ThemeMode.system, Brightness.light), AppPalette.light);
    });

    test('mode sombre : texte clair sur fond foncé', () {
      expect(AppPalette.dark.background.computeLuminance(), lessThan(0.05));
      expect(AppPalette.dark.ink.computeLuminance(), greaterThan(0.7));
    });
  });

  testWidgets('bouton soleil / lune : bascule jour → nuit', (tester) async {
    final cubit = ThemeCubit(storage);
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: cubit,
          child: const Scaffold(body: ThemeToggleButton()),
        ),
      ),
    );
    expect(find.byTooltip('Passer en mode nuit'), findsOneWidget);
    await tester.tap(find.byTooltip('Passer en mode nuit'));
    await tester.pump();
    expect(cubit.state, ThemeMode.dark);
    verify(() => storage.write(ThemeMode.dark)).called(1);
  });

  testWidgets('profil : carte Apparence avec Clair / Sombre / Auto', (tester) async {
    final cubit = ThemeCubit(storage);
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: cubit,
          child: const Scaffold(body: AppearanceCard()),
        ),
      ),
    );
    expect(find.text('Clair'), findsOneWidget);
    expect(find.text('Auto'), findsOneWidget);
    await tester.tap(find.text('Sombre'));
    await tester.pump();
    expect(cubit.state, ThemeMode.dark);
    expect(find.textContaining('Thème sombre'), findsOneWidget);
  });
}
