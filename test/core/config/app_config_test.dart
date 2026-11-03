import 'package:flutter_test/flutter_test.dart';
import 'package:grocery_app/core/config/app_config.dart';

void main() {
  const products = 'https://products.example.com/';
  const home = 'https://home.example.com';

  AppConfig parse({
    String flavor = 'dev',
    String productsUrl = products,
    String homeUrl = home,
    String privacy = '',
    String email = '',
    String? nativeFlavor,
  }) => AppConfig.parse(
    flavorName: flavor,
    productsApiBaseUrl: productsUrl,
    homeApiBaseUrl: homeUrl,
    privacyPolicyUrl: privacy,
    supportEmail: email,
    nativeFlavor: nativeFlavor,
  );

  test('parses a valid configuration and normalizes trailing slashes', () {
    final config = parse(flavor: 'prod', privacy: 'https://x.com/privacy');
    expect(config.flavor, Flavor.prod);
    expect(config.isProd, isTrue);
    expect(config.productsApiBaseUrl, products);
    expect(config.homeApiBaseUrl, 'https://home.example.com/');
    expect(config.privacyPolicyUrl, Uri.parse('https://x.com/privacy'));
    expect(config.supportEmail, isNull);
  });

  test('fails fast when FLAVOR is missing or unknown', () {
    expect(() => parse(flavor: ''), throwsStateError);
    expect(() => parse(flavor: 'qa'), throwsStateError);
  });

  test('rejects non-https and malformed URLs', () {
    expect(() => parse(productsUrl: 'http://insecure.com/'), throwsStateError);
    expect(() => parse(homeUrl: 'not a url'), throwsStateError);
    expect(() => parse(productsUrl: ''), throwsStateError);
    expect(() => parse(privacy: 'ftp://x.com'), throwsStateError);
  });

  test('flavor must match the native --flavor when present', () {
    expect(() => parse(nativeFlavor: 'prod'), throwsStateError);
    expect(parse(nativeFlavor: 'dev').flavor, Flavor.dev);
  });
}
