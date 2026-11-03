import 'package:flutter/material.dart' show ThemeMode;
import 'package:shared_preferences/shared_preferences.dart';

/// Typed access to non-sensitive local flags.
///
/// Nothing personal is stored here (docs/DECISIONS.md D-08): only UI
/// preferences and consent flags.
///
/// Uses the classic [SharedPreferences] store on purpose: it is the store
/// earlier app versions wrote to, so existing users keep their onboarding
/// flag and the legacy PII cache can be purged from it.
class AppPreferences {
  AppPreferences(this._prefs);

  final SharedPreferences _prefs;

  static const _onboardingSeenKey = 'onBoardingViewSeen';
  static const _localeKey = 'locale';
  static const _themeModeKey = 'themeMode';
  static const _analyticsConsentKey = 'analyticsConsent';

  /// Profile JSON (name, email, uid) cached in plain text by v1.0.0.
  static const legacyUserDataKey = 'User Data';

  static Future<AppPreferences> create() async {
    final preferences = AppPreferences(await SharedPreferences.getInstance());
    await preferences.purgeLegacyData();
    return preferences;
  }

  /// Removes PII written by earlier versions (audit finding S4).
  Future<void> purgeLegacyData() async {
    if (_prefs.containsKey(legacyUserDataKey)) {
      await _prefs.remove(legacyUserDataKey);
    }
  }

  bool get onboardingSeen => _prefs.getBool(_onboardingSeenKey) ?? false;

  Future<void> setOnboardingSeen() => _prefs.setBool(_onboardingSeenKey, true);

  /// `null` means "follow the device language".
  String? get localeCode => _prefs.getString(_localeKey);

  Future<void> setLocaleCode(String? code) async {
    if (code == null) {
      await _prefs.remove(_localeKey);
    } else {
      await _prefs.setString(_localeKey, code);
    }
  }

  ThemeMode get themeMode {
    final name = _prefs.getString(_themeModeKey);
    return ThemeMode.values.where((m) => m.name == name).firstOrNull ??
        ThemeMode.system;
  }

  Future<void> setThemeMode(ThemeMode mode) =>
      _prefs.setString(_themeModeKey, mode.name);

  /// `null` until the user has answered the consent prompt.
  bool? get analyticsConsent => _prefs.getBool(_analyticsConsentKey);

  Future<void> setAnalyticsConsent({required bool granted}) =>
      _prefs.setBool(_analyticsConsentKey, granted);
}
