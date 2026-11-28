import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/di/injector.dart';
import 'core/router/app_router.dart';
import 'core/router/pending_invite.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_cubit.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';

/// Largeur maximale du contenu sur grand écran.
const double maxContentWidth = 480;

/// Palette à utiliser selon le choix de l'utilisateur et le thème du téléphone.
AppPalette paletteFor(ThemeMode mode, Brightness platform) => switch (mode) {
  ThemeMode.dark => AppPalette.dark,
  ThemeMode.light => AppPalette.light,
  ThemeMode.system => platform == Brightness.dark ? AppPalette.dark : AppPalette.light,
};

class QuizArenaApp extends StatefulWidget {
  const QuizArenaApp({super.key});

  @override
  State<QuizArenaApp> createState() => _QuizArenaAppState();
}

class _QuizArenaAppState extends State<QuizArenaApp> with WidgetsBindingObserver {
  late final AuthBloc _authBloc = getIt<AuthBloc>()..add(const AuthCheckRequested());
  late final ThemeCubit _themeCubit = getIt<ThemeCubit>();
  late final GoRouter _router = createRouter(_authBloc, getIt<PendingInvite>());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  /// Mode « Auto » : le téléphone passe en sombre ou en clair.
  @override
  void didChangePlatformBrightness() => setState(() {});

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _router.dispose();
    super.dispose();
  }

  /// Les widgets lisent [AppColors] pendant leur construction : après un
  /// changement de palette, on les reconstruit tous (l'état et la navigation
  /// sont conservés).
  void _rebuildEverything() {
    if (!mounted) return;
    void rebuild(Element element) {
      element.markNeedsBuild();
      element.visitChildren(rebuild);
    }

    (context as Element).visitChildren(rebuild);
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _authBloc),
        BlocProvider.value(value: _themeCubit),
      ],
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, mode) {
          final palette = paletteFor(mode, WidgetsBinding.instance.platformDispatcher.platformBrightness);
          if (!identical(palette, AppColors.palette)) {
            AppColors.use(palette);
            WidgetsBinding.instance.addPostFrameCallback((_) => _rebuildEverything());
          }
          final dark = palette.brightness == Brightness.dark;

          return MaterialApp.router(
            title: 'QuizArena',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.of(palette),
            routerConfig: _router,
            // Textes Material en français : sélecteurs de date et d'heure, menus.
            locale: const Locale('fr'),
            supportedLocales: const [Locale('fr')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            // Écran large (web, ordinateur) : l'app garde une largeur de téléphone,
            // centrée, comme dans la maquette (390 px). Sans effet sur mobile.
            builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
              // Icônes de la barre d'état lisibles sur le fond de l'app.
              value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
              child: ColoredBox(
                color: dark ? const Color(0xFF0C0B10) : AppColors.segment,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: maxContentWidth),
                    // Les boîtes de dialogue (sélecteurs de date et d'heure…) se
                    // dimensionnent d'après MediaQuery : on leur donne la largeur
                    // réelle de l'app, sinon une fenêtre large les passe en mode
                    // paysage et elles débordent à droite.
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final media = MediaQuery.of(context);
                        return MediaQuery(
                          data: media.copyWith(size: Size(constraints.maxWidth, media.size.height)),
                          child: child!,
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
