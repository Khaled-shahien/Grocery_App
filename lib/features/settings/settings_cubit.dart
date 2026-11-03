import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:grocery_app/core/observability/analytics.dart';
import 'package:grocery_app/core/observability/crash_reporter.dart';
import 'package:grocery_app/core/storage/app_preferences.dart';

class SettingsState extends Equatable {
  const SettingsState({
    required this.themeMode,
    required this.onboardingSeen,
    this.locale,
    this.analyticsConsent,
  });

  /// `null` follows the device language.
  final Locale? locale;
  final ThemeMode themeMode;
  final bool onboardingSeen;

  /// `null` until the user answers the consent prompt.
  final bool? analyticsConsent;

  SettingsState copyWith({
    Locale? Function()? locale,
    ThemeMode? themeMode,
    bool? onboardingSeen,
    bool? analyticsConsent,
  }) {
    return SettingsState(
      locale: locale != null ? locale() : this.locale,
      themeMode: themeMode ?? this.themeMode,
      onboardingSeen: onboardingSeen ?? this.onboardingSeen,
      analyticsConsent: analyticsConsent ?? this.analyticsConsent,
    );
  }

  @override
  List<Object?> get props => [
    locale,
    themeMode,
    onboardingSeen,
    analyticsConsent,
  ];
}

class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit({
    required AppPreferences preferences,
    required AnalyticsService analytics,
    required CrashReporter crashReporter,
  }) : _preferences = preferences,
       _analytics = analytics,
       _crashReporter = crashReporter,
       super(
         SettingsState(
           locale: preferences.localeCode == null
               ? null
               : Locale(preferences.localeCode!),
           themeMode: preferences.themeMode,
           onboardingSeen: preferences.onboardingSeen,
           analyticsConsent: preferences.analyticsConsent,
         ),
       ) {
    unawaited(_applyConsent(state.analyticsConsent ?? false));
  }

  static const supportedLanguageCodes = ['en', 'ar'];

  final AppPreferences _preferences;
  final AnalyticsService _analytics;
  final CrashReporter _crashReporter;

  Future<void> setLocale(Locale? locale) async {
    emit(state.copyWith(locale: () => locale));
    await _preferences.setLocaleCode(locale?.languageCode);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    emit(state.copyWith(themeMode: mode));
    await _preferences.setThemeMode(mode);
  }

  Future<void> completeOnboarding() async {
    if (state.onboardingSeen) return;
    emit(state.copyWith(onboardingSeen: true));
    await _preferences.setOnboardingSeen();
  }

  Future<void> setAnalyticsConsent({required bool granted}) async {
    emit(state.copyWith(analyticsConsent: granted));
    await _preferences.setAnalyticsConsent(granted: granted);
    await _applyConsent(granted);
  }

  /// Collection is off by default (manifest/Info.plist) and only enabled
  /// after explicit consent.
  Future<void> _applyConsent(bool granted) async {
    await _analytics.setCollectionEnabled(enabled: granted);
    await _crashReporter.setCollectionEnabled(enabled: granted);
  }
}
