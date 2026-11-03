import 'package:flutter_test/flutter_test.dart';
import 'package:grocery_app/core/money/money.dart';

void main() {
  group('Money', () {
    test('fromMajor converts to exact piasters', () {
      expect(Money.fromMajor(25).minor, 2500);
      expect(Money.fromMajor(19.99).minor, 1999);
      expect(Money.fromMajor(0.1 + 0.2).minor, 30); // no float drift
    });

    test('fromMajor rejects non-finite values', () {
      expect(() => Money.fromMajor(double.nan), throwsArgumentError);
      expect(() => Money.fromMajor(double.infinity), throwsArgumentError);
    });

    test('arithmetic is exact', () {
      const a = Money(1999);
      expect((a * 3).minor, 5997);
      expect((a + const Money(1)).minor, 2000);
      expect((a - const Money(999)).minor, 1000);
      // 0.1 + 0.2 summed 10 times stays exact.
      final total = List.filled(10, Money.fromMajor(0.3)).sum();
      expect(total, const Money(300));
    });

    test('comparison and equality', () {
      expect(const Money(100) > const Money(99), isTrue);
      expect(const Money(100) < const Money(99), isFalse);
      expect(const Money(100), const Money(100));
      expect(const Money(5).compareTo(const Money(9)), lessThan(0));
      expect(const Money.zero().isZero, isTrue);
    });

    test('formats EGP in English and Arabic', () {
      expect(const Money(2500).format('en'), 'EGP 25');
      expect(const Money(1999).format('en'), 'EGP 19.99');
      final arabic = const Money(2500).format('ar');
      expect(arabic, contains('ج.م.'));
    });

    test('empty sum is zero', () {
      expect(<Money>[].sum(), const Money.zero());
    });
  });
}
