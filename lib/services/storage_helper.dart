import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';

class StorageHelper {
  static SharedPreferences? _instance;
  static bool _hasError = false;

  /// Get SharedPreferences instance with error handling
  static Future<SharedPreferences?> getInstance() async {
    if (_hasError) {
      return null;
    }

    try {
      _instance ??= await SharedPreferences.getInstance();
      return _instance;
    } catch (e) {
      _hasError = true;
      return null;
    }
  }

  /// Safe getString with error handling
  static Future<String?> getString(String key) async {
    final prefs = await getInstance();
    if (prefs == null) {
      return null;
    }

    try {
      return prefs.getString(key);
    } catch (e) {
      return null;
    }
  }

  /// Safe setString with error handling
  static Future<bool> setString(String key, String value) async {
    final prefs = await getInstance();
    if (prefs == null) {
      return false;
    }

    try {
      return await prefs.setString(key, value);
    } catch (e) {
      return false;
    }
  }

  /// Safe remove with error handling
  static Future<bool> remove(String key) async {
    final prefs = await getInstance();
    if (prefs == null) {
      return false;
    }

    try {
      return await prefs.remove(key);
    } catch (e) {
      return false;
    }
  }

  static bool get isAvailable => (!_hasError && _instance != null);

  static void resetErrorState() {
    _hasError = false;
    _instance = null;
  }
}
