import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grocery_app/core/theme/app_theme.dart';
import 'package:grocery_app/l10n/gen/app_localizations.dart';
import 'package:grocery_app/l10n/gen/app_localizations_ar.dart';
import 'package:grocery_app/l10n/gen/app_localizations_en.dart';

/// English strings for non-widget tests.
final AppLocalizations l10nEn = AppLocalizationsEn();

/// Arabic strings for non-widget tests.
final AppLocalizations l10nAr = AppLocalizationsAr();

/// Wraps [child] in a MaterialApp with the real themes and localizations.
Widget testApp(
  Widget child, {
  Locale locale = const Locale('en'),
  ThemeMode themeMode = ThemeMode.light,
  double textScale = 1,
}) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light(),
    darkTheme: AppTheme.dark(),
    themeMode: themeMode,
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(textScale)),
      child: child!,
    ),
    home: child,
  );
}

extension PumpApp on WidgetTester {
  Future<void> pumpApp(
    Widget child, {
    Locale locale = const Locale('en'),
    ThemeMode themeMode = ThemeMode.light,
    double textScale = 1,
  }) {
    return pumpWidget(
      testApp(
        child,
        locale: locale,
        themeMode: themeMode,
        textScale: textScale,
      ),
    );
  }
}
