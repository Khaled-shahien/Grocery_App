import 'package:equatable/equatable.dart';
import 'package:intl/intl.dart';

/// An exact amount of Egyptian pounds stored in minor units (piasters).
///
/// Arithmetic is integer-only, so totals never drift the way `double` sums
/// do (docs/DECISIONS.md D-10).
final class Money extends Equatable implements Comparable<Money> {
  const Money(this.minor);

  const Money.zero() : minor = 0;

  /// Converts a decimal major-unit amount (e.g. `25.5` EGP) at the data
  /// boundary. Rounds half away from zero to the nearest piaster.
  factory Money.fromMajor(num major) {
    if (major.isNaN || major.isInfinite) {
      throw ArgumentError.value(major, 'major', 'must be finite');
    }
    return Money((major * 100).round());
  }

  static const currencyCode = 'EGP';

  final int minor;

  double get major => minor / 100;

  bool get isZero => minor == 0;

  Money operator +(Money other) => Money(minor + other.minor);

  Money operator -(Money other) => Money(minor - other.minor);

  Money operator *(int quantity) => Money(minor * quantity);

  bool operator >(Money other) => minor > other.minor;

  bool operator <(Money other) => minor < other.minor;

  /// Formats for display in the given locale, e.g. `EGP 25.00` (en) or
  /// `‏25.00 ج.م.‏` (ar). Whole amounts drop the decimals.
  String format(String locale) {
    final formatter = NumberFormat.currency(
      locale: locale,
      name: currencyCode,
      symbol: locale.startsWith('ar') ? 'ج.م.' : 'EGP ',
      decimalDigits: minor % 100 == 0 ? 0 : 2,
    );
    return formatter.format(major);
  }

  @override
  int compareTo(Money other) => minor.compareTo(other.minor);

  @override
  List<Object?> get props => [minor];

  @override
  String toString() => 'Money($minor)';
}

extension MoneyIterableSum on Iterable<Money> {
  Money sum() => fold(const Money.zero(), (total, m) => total + m);
}
