import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class StorageService {
  static late SharedPreferences _prefs;

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // --- String Methods ---
  static Future<bool> setString(String key, String value) async {
    return await _prefs.setString(key, value);
  }

  static String? getString(String key) {
    return _prefs.getString(key);
  }

  // --- Bool Methods ---
  static Future<bool> setBool(String key, bool value) async {
    return await _prefs.setBool(key, value);
  }

  static bool? getBool(String key) {
    return _prefs.getBool(key);
  }

  // --- Int Methods ---
  static Future<bool> setInt(String key, int value) async {
    return await _prefs.setInt(key, value);
  }

  static int? getInt(String key) {
    return _prefs.getInt(key);
  }

  // --- Object Methods (JSON Encoding/Decoding) ---
  static Future<bool> setObject(String key, Object value) async {
    final String jsonString = jsonEncode(value);
    return await _prefs.setString(key, jsonString);
  }

  static Map<String, dynamic>? getObject(String key) {
    final String? jsonString = _prefs.getString(key);
    if (jsonString != null) {
      try {
        return jsonDecode(jsonString) as Map<String, dynamic>;
      } catch (e) {
        print('Error decoding object for key $key: $e');
        return null;
      }
    }
    return null;
  }
  
  static Future<bool> setList(String key, List<Object> list) async {
    final String jsonString = jsonEncode(list);
    return await _prefs.setString(key, jsonString);
  }
  
  static List<dynamic>? getList(String key) {
    final String? jsonString = _prefs.getString(key);
    if (jsonString != null) {
      try {
        return jsonDecode(jsonString) as List<dynamic>;
      } catch (e) {
        print('Error decoding list for key $key: $e');
        return null;
      }
    }
    return null;
  }

  // --- Utility Methods ---
  static Future<bool> remove(String key) async {
    return await _prefs.remove(key);
  }

  static Future<bool> clear() async {
    return await _prefs.clear();
  }

  static Map<String, Object?> dumpAll() {
    final keys = _prefs.getKeys().toList()..sort();
    return {for (final key in keys) key: _prefs.get(key)};
  }
}
