import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Small JSON documents kept on the phone, such as the last product list and
/// the cart of someone who shops without an account.
///
/// Nothing that names a person belongs here (docs/DECISIONS.md D-08). An
/// account appears by its opaque id only.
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

  /// What [key] holds for the account [uid].
  Object? readFor(String uid, String key) => switch (read(key)) {
    final Map<String, Object?> accounts => accounts[uid],
    _ => null,
  };

  /// Stores [value] under [key] for the account [uid]; null removes it.
  Future<void> writeFor(String uid, String key, Object? value) {
    final accounts = switch (read(key)) {
      final Map<String, Object?> accounts => {...accounts},
      _ => <String, Object?>{},
    };
    value == null ? accounts.remove(uid) : accounts[uid] = value;
    return accounts.isEmpty ? remove(key) : write(key, accounts);
  }
}
