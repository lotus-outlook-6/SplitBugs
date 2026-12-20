import 'package:flutter/material.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'dart:async';

class ThemeProvider extends ChangeNotifier {
  static const String _themeKey = 'app_theme_preference';

  String _currentThemeId = 'system';
  Timer? _splitsbugTimer;

  ThemeProvider() {
    _loadTheme();
  }

  String get currentThemeId => _currentThemeId;

  /// The effective ID resolved for the current time (for 'splitsbug' mode)
  String get resolvedThemeId {
    if (_currentThemeId != 'splitsbug') return _currentThemeId;
    return _getSplitsbugThemeForNow();
  }

  String _getSplitsbugThemeForNow() {
    final hour = DateTime.now().hour;
    // 4:00 AM – 3:00 PM → Light White
    if (hour >= 4 && hour < 15) return 'light_white';
    // 3:00 PM – 6:00 PM → Light Cream
    if (hour >= 15 && hour < 18) return 'light_cream';
    // 6:00 PM – 12:00 AM (midnight) → Dark Grey
    if (hour >= 18 && hour < 24) return 'dark_grey';
    // 12:00 AM – 4:00 AM → AMOLED
    return 'dark_amoled';
  }

  ThemeMode get themeMode {
    final resolved = resolvedThemeId;
    if (resolved == 'system') return ThemeMode.system;
    if (resolved.startsWith('dark_')) return ThemeMode.dark;
    return ThemeMode.light;
  }

  void _loadTheme() {
    final savedTheme = StorageService.getString(_themeKey);
    if (savedTheme != null) {
      _currentThemeId = savedTheme;
    }
    _startSplitsbugTimerIfNeeded();
    // No notifyListeners() here since this runs in constructor
  }

  void setTheme(String themeId) {
    if (_currentThemeId != themeId) {
      _currentThemeId = themeId;
      StorageService.setString(_themeKey, themeId);
      _startSplitsbugTimerIfNeeded();
      notifyListeners();
    }
  }

  void resetToDefault() {
    _splitsbugTimer?.cancel();
    _currentThemeId = 'system';
    notifyListeners();
  }

  void _startSplitsbugTimerIfNeeded() {
    _splitsbugTimer?.cancel();
    if (_currentThemeId == 'splitsbug') {
      // Check every minute
      _splitsbugTimer = Timer.periodic(const Duration(minutes: 1), (_) {
        notifyListeners();
      });
    }
  }

  @override
  void dispose() {
    _splitsbugTimer?.cancel();
    super.dispose();
  }
}
