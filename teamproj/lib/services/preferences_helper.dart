import 'package:shared_preferences/shared_preferences.dart';

class PreferencesHelper {
  static Future<void> setDarkModeEnabled(bool isEnabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('darkModeEnabled', isEnabled);
  }

  static Future<bool> areDarkModeEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('darkModeEnabled') ?? true; // Default to true
  }
}
