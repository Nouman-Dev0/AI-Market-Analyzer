import 'package:flutter/widgets.dart'; // Imports the widget basics (Element, WidgetsBinding)
import 'package:material_ui/material_ui.dart'; // Imports ThemeMode
import 'package:shared_preferences/shared_preferences.dart'; // Saves the choice on the phone

import 'app_colors.dart'; // Imports the app colors

/// Holds the theme choice: System, Light or Dark.
/// It sets AppColors.isDark, saves the choice, and redraws the whole app.
class ThemeController extends ChangeNotifier with WidgetsBindingObserver {
  static const String _key = 'theme_mode'; // Where the choice is saved

  ThemeMode _mode; // The choice made by the user

  ThemeController._(this._mode) {
    WidgetsBinding.instance.addObserver(this); // Listens for the phone switching light/dark
    _apply(); // Sets AppColors before the first screen is drawn
  }

  ThemeMode get mode => _mode; // The current choice

  /// Reads the saved choice. Call once in main(), before runApp.
  static Future<ThemeController> load() async {
    var mode = ThemeMode.system; // Default: follow the phone
    try {
      final prefs = await SharedPreferences.getInstance();
      switch (prefs.getString(_key)) {
        case 'light':
          mode = ThemeMode.light;
          break;
        case 'dark':
          mode = ThemeMode.dark;
          break;
      }
    } catch (_) {
      // If reading fails the app simply follows the phone.
    }
    return ThemeController._(mode);
  }

  void _apply() { // Turns the choice into AppColors.isDark
    switch (_mode) {
      case ThemeMode.dark:
        AppColors.isDark = true;
        break;
      case ThemeMode.light:
        AppColors.isDark = false;
        break;
      case ThemeMode.system:
        AppColors.isDark =
            WidgetsBinding.instance.platformDispatcher.platformBrightness ==
                Brightness.dark;
        break;
    }
  }

  Future<void> setMode(ThemeMode mode) async { // Called when the user picks an option
    if (mode == _mode) return;
    _mode = mode;
    _apply();
    notifyListeners();
    _rebuildEverything();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, mode.name);
    } catch (_) {
      // Saving is a bonus; the theme still works for this session.
    }
  }

  @override
  void didChangePlatformBrightness() { // The phone switched light/dark
    if (_mode != ThemeMode.system) return;
    final before = AppColors.isDark;
    _apply();
    if (before != AppColors.isDark) {
      notifyListeners();
      _rebuildEverything();
    }
  }

  /// Colours are read from AppColors while a screen is built, and some widgets
  /// are const (never rebuilt by their parent). So every element is told to
  /// rebuild. The screens, scroll positions and typed text stay as they are.
  void _rebuildEverything() {
    void rebuild(Element element) {
      element.markNeedsBuild();
      element.visitChildren(rebuild);
    }

    WidgetsBinding.instance.rootElement?.visitChildren(rebuild);
  }
}