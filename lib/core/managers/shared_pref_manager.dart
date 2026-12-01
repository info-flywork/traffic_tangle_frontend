import 'package:shared_preferences/shared_preferences.dart';

/// SharedPreferences singleton. `AppInit` içinde `init()` çağrılır.
final class SharedPrefManager {
  SharedPrefManager._();

  static final SharedPrefManager instance = SharedPrefManager._();

  late SharedPreferences _prefs;

  static const _isFirstLaunchKey = 'is_first_launch';

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  /// QueryCache disk katmanı için (SharedPrefQueryStore).
  SharedPreferences get prefs => _prefs;

  bool get isFirstLaunch => _prefs.getBool(_isFirstLaunchKey) ?? true;

  Future<void> setFirstLaunchCompleted() =>
      _prefs.setBool(_isFirstLaunchKey, false);
}
