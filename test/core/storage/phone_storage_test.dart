import 'package:flutter_test/flutter_test.dart';
import 'package:grocery_app/core/storage/json_store.dart';
import 'package:grocery_app/features/cart/data/preferences_cart_store.dart';
import 'package:grocery_app/features/cart/domain/entities/cart.dart';
import 'package:grocery_app/features/favorites/data/preferences_favorites_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/builders.dart';

void main() {
  late JsonStore store;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'number': 5, 'broken': '{"a":'});
    store = await JsonStore.create();
  });

  test('reads what it wrote, and nothing it cannot understand', () async {
    await store.write('key', {
      'a': [1, 2],
    });
    expect(store.read('key'), {
      'a': [1, 2],
    });
    await store.remove('key');
    expect(store.read('key'), isNull);
    expect(store.read('number'), isNull);
    expect(store.read('broken'), isNull);
  });

  test('the cart of a guest survives a restart', () async {
    final phone = PreferencesCartStore(store);
    expect(phone.readGuestCart().isEmpty, isTrue);
    final cart = Cart([cartItem('a', quantity: 3), cartItem('b')]);
    await phone.writeGuestCart(cart);
    await phone.writeTicked({'b'});

    final next = PreferencesCartStore(await JsonStore.create());
    expect(next.readGuestCart(), cart);
    expect(next.readTicked(), {'b'});

    await next.writeGuestCart(const Cart.empty());
    await next.writeTicked(const {});
    expect(store.read(PreferencesCartStore.guestCartKey), isNull);
    expect(store.read(PreferencesCartStore.tickedKey), isNull);
  });

  test('damaged entries are skipped, the rest stays', () async {
    final phone = PreferencesCartStore(store);
    await phone.writeGuestCart(Cart([cartItem('a')]));
    final json = store.read(PreferencesCartStore.guestCartKey)! as List;
    await store.write(PreferencesCartStore.guestCartKey, [
      5,
      {'productId': 'x'},
      ...json,
    ]);
    expect(phone.readGuestCart().items.map((i) => i.productId), ['a']);
    await store.write(PreferencesCartStore.tickedKey, ['a', 7]);
    expect(phone.readTicked(), {'a'});
  });

  test('the favorites of a guest survive a restart, in order', () async {
    final phone = PreferencesFavoritesStore(store);
    final favorites = [
      product('b', oldPriceMinor: 3000),
      product('a', nameEn: 'Apples', unit: 'kg'),
    ];
    await phone.write(favorites);
    expect(phone.read().map((p) => p.id), ['b', 'a']);
    expect(phone.read().last.nameEn, 'Apples');
    await phone.write(const []);
    expect(phone.read(), isEmpty);
  });
}
