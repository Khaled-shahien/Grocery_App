import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Small JSON documents kept on the phone, such as the last product list and
/// the cart of someone who shops without an account.
///
/// Nothing that identifies a person belongs here (docs/DECISIONS.md D-08).
class JsonStore {
  const JsonStore(this._prefs);

  static Future<JsonStore> create() async =>
      JsonStore(await SharedPreferences.getInstance());

  final SharedPreferences _prefs;

  /// The stored value, or null when there is none or it cannot be read.
  Object? read(String key) {
    try {
      final text = _prefs.getString(key);
      return text == null ? null : jsonDecode(text);
    } on Object {
      // Damaged, or written as another type: the same as not there.
      return null;
    }
  }

  Future<void> write(String key, Object value) =>
      _prefs.setString(key, jsonEncode(value));

  Future<void> remove(String key) => _prefs.remove(key);
}
