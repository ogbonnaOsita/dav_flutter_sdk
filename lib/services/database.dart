import 'package:shared_preferences/shared_preferences.dart';

/// Minimal key-value storage wrapper around SharedPreferences.
///
/// Notes:
/// - This is used sparingly; native layers own verification state.
/// - Methods return sensible defaults to avoid null handling in callers.
class Database {
  SharedPreferences? _prefs;

  Future<SharedPreferences> _instance() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  /// Saves a value by key.
  /// If [value] is null, the key will be removed.
  Future<bool> save(String key, Object? value) async {
    final prefs = await _instance();
    if (value == null) return prefs.remove(key);

    if (value is String) {
      return prefs.setString(key, value);
    } else if (value is int) {
      return prefs.setInt(key, value);
    } else if (value is double) {
      return prefs.setDouble(key, value);
    } else if (value is List<String>) {
      return prefs.setStringList(key, value);
    } else if (value is bool) {
      return prefs.setBool(key, value);
    }
    // Unsupported type
    return false;
  }

  /// Fetches a String or returns empty string if unset.
  Future<String> getString(String key) async {
    final prefs = await _instance();
    return prefs.getString(key) ?? '';
  }

  /// Fetches a bool or returns false if unset.
  Future<bool> getBool(String key) async {
    final prefs = await _instance();
    return prefs.getBool(key) ?? false;
  }

  /// Fetches an int or returns 0 if unset.
  Future<int> getInt(String key) async {
    final prefs = await _instance();
    return prefs.getInt(key) ?? 0;
  }

  /// Fetches a double or returns 0.0 if unset.
  Future<double> getDouble(String key) async {
    final prefs = await _instance();
    return prefs.getDouble(key) ?? 0.0;
  }

  /// Fetches a String list or returns [] if unset.
  Future<List<String>> getStringList(String key) async {
    final prefs = await _instance();
    return prefs.getStringList(key) ?? <String>[];
  }

  /// Removes a key.
  Future<bool> remove(String key) async {
    final prefs = await _instance();
    return prefs.remove(key);
  }

  /// Returns true if key exists.
  Future<bool> contains(String key) async {
    final prefs = await _instance();
    return prefs.containsKey(key);
  }

  /// Clears all stored keys for this app.
  Future<bool> clear() async {
    final prefs = await _instance();
    return prefs.clear();
  }
}
