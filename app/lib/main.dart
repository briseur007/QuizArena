import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/di/injector.dart';
import 'core/theme/theme_cubit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  configureDependencies();
  // Thème choisi lu avant le premier affichage : pas de flash de l'autre thème.
  await getIt<ThemeCubit>().load();
  runApp(const QuizArenaApp());
}
