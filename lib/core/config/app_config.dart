import 'package:equatable/equatable.dart';
import 'package:flutter/services.dart' show appFlavor;

enum Flavor { dev, staging, prod }

/// Build-time configuration, injected with `--dart-define-from-file`
/// (see `config/README.md`). Nothing here is secret.
class AppConfig extends Equatable {
  const AppConfig({
    required this.flavor,
    required this.productsApiBaseUrl,
    required this.homeApiBaseUrl,
    this.privacyPolicyUrl,
    this.supportEmail,
  });

  /// Reads the values compiled in with `--dart-define(-from-file)`.
  ///
  /// Throws a [StateError] with setup instructions when the defines are
  /// missing or malformed, so misconfigured builds fail fast at startup
  /// instead of calling the wrong backend.
  factory AppConfig.fromEnvironment() {
    const flavorName = String.fromEnvironment('FLAVOR');
    const productsUrl = String.fromEnvironment('PRODUCTS_API_BASE_URL');
    const homeUrl = String.fromEnvironment('HOME_API_BASE_URL');
    const privacyUrl = String.fromEnvironment('PRIVACY_POLICY_URL');
    const supportEmail = String.fromEnvironment('SUPPORT_EMAIL');

    // Every argument is passed explicitly: these consts look "empty" to the
    // analyzer but carry real values at build time.
    return AppConfig.parse(
      flavorName: flavorName,
      productsApiBaseUrl: productsUrl,
      homeApiBaseUrl: homeUrl,
      privacyPolicyUrl: privacyUrl,
      supportEmail: supportEmail,
      nativeFlavor: appFlavor,
    );
  }

  /// Validates raw values; exposed for tests.
  factory AppConfig.parse({
    required String flavorName,
    required String productsApiBaseUrl,
    required String homeApiBaseUrl,
    String privacyPolicyUrl = '',
    String supportEmail = '',
    String? nativeFlavor,
  }) {
    final flavor = Flavor.values.where((f) => f.name == flavorName).firstOrNull;
    if (flavor == null) {
      throw StateError(
        'Missing or invalid FLAVOR "$flavorName". Run with '
        '--dart-define-from-file=config/<dev|staging|prod>.json '
        '(see config/README.md).',
      );
    }
    if (nativeFlavor != null && nativeFlavor != flavorName) {
      throw StateError(
        'FLAVOR "$flavorName" does not match --flavor "$nativeFlavor".',
      );
    }
    return AppConfig(
      flavor: flavor,
      productsApiBaseUrl: _requireHttpsBaseUrl(
        'PRODUCTS_API_BASE_URL',
        productsApiBaseUrl,
      ),
      homeApiBaseUrl: _requireHttpsBaseUrl('HOME_API_BASE_URL', homeApiBaseUrl),
      privacyPolicyUrl: privacyPolicyUrl.isEmpty
          ? null
          : Uri.parse(_requireHttpsUrl('PRIVACY_POLICY_URL', privacyPolicyUrl)),
      supportEmail: supportEmail.isEmpty ? null : supportEmail,
    );
  }

  final Flavor flavor;
  final String productsApiBaseUrl;
  final String homeApiBaseUrl;
  final Uri? privacyPolicyUrl;
  final String? supportEmail;

  bool get isProd => flavor == Flavor.prod;

  static String _requireHttpsBaseUrl(String key, String value) {
    final url = _requireHttpsUrl(key, value);
    return url.endsWith('/') ? url : '$url/';
  }

  static String _requireHttpsUrl(String key, String value) {
    final uri = Uri.tryParse(value);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      throw StateError('$key must be an absolute https:// URL, got "$value".');
    }
    return value;
  }

  @override
  List<Object?> get props => [
    flavor,
    productsApiBaseUrl,
    homeApiBaseUrl,
    privacyPolicyUrl,
    supportEmail,
  ];
}
