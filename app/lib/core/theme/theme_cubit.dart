import 'package:bloc/bloc.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:shared_preferences/shared_preferences.dart';

/// Thème choisi, gardé sur l'appareil (il survit à la déconnexion).
class ThemeStorage {
  ThemeStorage(this._prefs);

  final SharedPreferencesAsync _prefs;
  static const _key = 'settings.theme';

  Future<ThemeMode> read() async {
    final value = await _prefs.getString(_key);
    return ThemeMode.values.where((m) => m.name == value).firstOrNull ?? ThemeMode.system;
  }

  Future<void> write(ThemeMode mode) => _prefs.setString(_key, mode.name);
}

/// Thème de l'app : clair, sombre, ou celui du téléphone (« Auto »).
class ThemeCubit extends Cubit<ThemeMode> {
  ThemeCubit(this._storage) : super(ThemeMode.system);

  final ThemeStorage _storage;

  /// Au démarrage, avant le premier affichage (pas de flash de l'autre thème).
  Future<void> load() async => emit(await _storage.read());

  Future<void> select(ThemeMode mode) async {
    if (mode == state) return;
    emit(mode);
    await _storage.write(mode);
  }
}
