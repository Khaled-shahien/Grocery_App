import 'package:flutter_test/flutter_test.dart';
import 'package:grocery_app/core/money/money.dart';
import 'package:grocery_app/features/catalog/data/dtos/catalog_response_dto.dart';
import 'package:grocery_app/features/catalog/data/dtos/product_dto.dart';
import 'package:grocery_app/features/catalog/domain/entities/catalog.dart';
import 'package:grocery_app/features/catalog/domain/product_query.dart';

import '../../helpers/builders.dart';

void main() {
  group('ProductDto', () {
    test('parses the API shape and converts prices to Money', () {
      final dto = ProductDto.tryParse(const {
        'id': 'p1',
        'name': 'تفاح',
        'nameEn': 'Apple',
        'price': 19.99,
        'oldPrice': '25',
        'rating': 4.5,
        'imageUrl': 'https://images.example.com/a.jpg',
        'unit': 'kg',
      })!;
      final entity = dto.toEntity(categoryId: 'fruits');
      expect(entity.price, const Money(1999));
      expect(entity.oldPrice, const Money(2500));
      expect(entity.localizedName('en'), 'Apple');
      expect(entity.localizedName('ar'), 'تفاح');
      expect(entity.categoryId, 'fruits');
      expect(entity.discountPercent, 20);
    });

    test('rejects items missing required fields or with unsafe data', () {
      const base = {
        'id': 'p1',
        'name': 'x',
        'price': 1,
        'imageUrl': 'https://a.com/i.jpg',
      };
      expect(ProductDto.tryParse(base), isNotNull);
      for (final broken in <Map<String, Object?>>[
        {...base, 'id': null},
        {...base, 'name': '  '},
        {...base, 'price': 'free'},
        {...base, 'price': -5},
        {...base, 'imageUrl': 'http://insecure.com/i.jpg'},
        {...base, 'imageUrl': 'javascript:alert(1)'},
      ]) {
        expect(ProductDto.tryParse(broken), isNull, reason: '$broken');
      }
    });

    test('drops out-of-range optional values instead of failing', () {
      final dto = ProductDto.tryParse(const {
        'id': 'p1',
        'name': 'x',
        'price': 1,
        'imageUrl': 'https://a.com/i.jpg',
        'rating': 9,
        'oldPrice': -1,
      })!;
      expect(dto.rating, isNull);
      expect(dto.oldPrice, isNull);
    });

    test('JSON round-trip through the favorites document shape', () {
      final original = product(
        'p1',
        nameEn: 'Apple',
        oldPriceMinor: 3000,
        unit: 'kg',
      );
      final json = ProductDto.fromEntity(original).toJson();
      expect(json.keys, containsAll(['id', 'name', 'price', 'imageUrl']));
      final restored = ProductDto.tryParse(
        json,
      )!.toEntity(categoryId: 'fruits');
      expect(restored, original);
    });
  });

  group('CatalogResponseDto', () {
    test('parses the real response and skips malformed items', () {
      final json = {
        'categories': {
          ...catalogJson.first['categories']!,
          'bakery': [
            {'id': 'b1'}, // malformed
            'not a map',
          ],
          'fruits': [
            ...catalogJson.first['categories']!['fruits']!,
            catalogJson.first['categories']!['fruits']!.first, // duplicate id
          ],
        },
      };
      final dto = CatalogResponseDto.fromJson(json);
      expect(dto.skippedItems, 3);
      final catalog = dto.toEntity();
      expect(catalog.productsIn('fruits'), hasLength(2));
      expect(catalog.productsIn('bakery'), isEmpty);
      expect(catalog.productById('dairy_001')?.price, const Money(3000));
    });

    test('throws FormatException when the envelope is wrong', () {
      expect(
        () => CatalogResponseDto.fromJson(const {'items': <Object>[]}),
        throwsFormatException,
      );
    });
  });

  group('Catalog', () {
    test('orders known categories first, then new ones alphabetically', () {
      final c = catalog({
        'zucchini': [product('z')],
        'egg': [product('e')],
        'fruits': [product('f1'), product('f2')],
        'apples': [product('a')],
      });
      expect(c.categories.map((x) => x.id), [
        'fruits',
        'egg',
        'apples',
        'zucchini',
      ]);
      expect(c.categories.first.productCount, 2);
      expect(c.allProducts.map((p) => p.id), ['f1', 'f2', 'e', 'a', 'z']);
    });

    test('is immutable', () {
      final c = catalog({
        'fruits': [product('f')],
      });
      expect(
        () => c.productsIn('fruits').add(product('x')),
        throwsUnsupportedError,
      );
    });
  });

  group('queryProducts', () {
    final apple = product(
      'a',
      name: 'تفاح أحمر',
      nameEn: 'Red apple',
      priceMinor: 3000,
      rating: 4.1,
    );
    final orange = product(
      'o',
      name: 'برتقالة',
      nameEn: 'Orange',
      priceMinor: 1000,
      rating: 4.9,
      oldPriceMinor: 2000,
    );
    final milk = product(
      'm',
      name: 'حليب',
      nameEn: 'Milk',
      priceMinor: 2000,
      rating: null,
      categoryId: CategoryIds.dairy,
    );
    final all = [apple, orange, milk];

    test(
      'matches Arabic and English names, ignoring case and letter variants',
      () {
        expect(queryProducts(all, query: 'APPLE'), [apple]);
        expect(queryProducts(all, query: 'احمر'), [apple]); // أحمر
        expect(queryProducts(all, query: 'برتقاله'), [orange]); // ة → ه
        expect(queryProducts(all, query: 'xyz'), isEmpty);
      },
    );

    test('filters by category', () {
      expect(queryProducts(all, categoryId: CategoryIds.dairy), [milk]);
    });

    test('sorts', () {
      expect(queryProducts(all, sort: ProductSort.priceLowHigh), [
        orange,
        milk,
        apple,
      ]);
      expect(queryProducts(all, sort: ProductSort.priceHighLow), [
        apple,
        milk,
        orange,
      ]);
      expect(queryProducts(all, sort: ProductSort.rating).first, orange);
      expect(queryProducts(all, sort: ProductSort.discount).first, orange);
    });

    test('relevance puts prefix matches first and is otherwise stable', () {
      final applePie = product('p', name: 'فطيرة', nameEn: 'Apple pie');
      expect(queryProducts([apple, applePie], query: 'apple'), [
        applePie,
        apple,
      ]);
      expect(queryProducts(all), all);
    });
  });
}
