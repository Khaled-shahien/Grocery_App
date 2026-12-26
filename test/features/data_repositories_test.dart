import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grocery_app/core/error/failure.dart';
import 'package:grocery_app/core/error/failure_mapper.dart';
import 'package:grocery_app/core/error/result.dart';
import 'package:grocery_app/core/firebase/firestore_paths.dart';
import 'package:grocery_app/core/money/money.dart';
import 'package:grocery_app/features/auth/data/repositories/firebase_auth_repository.dart';
import 'package:grocery_app/features/auth/data/repositories/user_data_purger.dart';
import 'package:grocery_app/features/auth/domain/entities/app_user.dart';
import 'package:grocery_app/features/cart/data/cart_item_dto.dart';
import 'package:grocery_app/features/cart/data/firestore_cart_repository.dart';
import 'package:grocery_app/features/cart/domain/entities/cart.dart';
import 'package:grocery_app/features/favorites/data/firestore_favorites_repository.dart';
import 'package:mock_exceptions/mock_exceptions.dart';

import '../helpers/builders.dart';
import '../helpers/fakes.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late FailureMapper mapper;

  setUp(() {
    firestore = FakeFirebaseFirestore();
    mapper = FailureMapper(RecordingCrashReporter());
  });

  group('FirestoreCartRepository', () {
    late FirestoreCartRepository repo;
    setUp(
      () => repo = FirestoreCartRepository(
        firestore: firestore,
        failureMapper: mapper,
      ),
    );

    test(
      'writes the documented schema (integer money, clamped quantity)',
      () async {
        await repo.putItem(
          'alice',
          cartItem('a', quantity: 3, priceMinor: 1999),
        );
        final doc = await firestore.cartItemsOf('alice').doc('a').get();
        final data = doc.data()!;
        expect(data['productId'], 'a');
        expect(data['unitPriceMinor'], 1999);
        expect(data['quantity'], 3);
        expect(data['updatedAt'], isNotNull);
        expect(data.keys, isNot(contains('price'))); // no floating money
      },
    );

    test('streams the cart and skips corrupt documents', () async {
      await repo.putItem('alice', cartItem('a', quantity: 2, priceMinor: 500));
      await firestore.cartItemsOf('alice').doc('bad').set({'name': 'x'});
      final cart = await repo.watchCart('alice').first;
      expect(cart.items.map((i) => i.productId), ['a']);
      expect(cart.items.single.unitPrice, const Money(500));
      expect(cart.quantityOf('a'), 2);
    });

    test('users are isolated and removal works', () async {
      await repo.putItem('alice', cartItem('a'));
      await repo.putItem('bob', cartItem('b'));
      await repo.removeItem('alice', 'a');
      expect((await repo.watchCart('alice').first).isEmpty, isTrue);
      expect((await repo.watchCart('bob').first).quantityOf('b'), 1);
    });

    test('merging keeps the larger quantity and can be repeated', () async {
      await repo.putItem('alice', cartItem('a', quantity: 5));
      await repo.putItem('alice', cartItem('b'));
      final guest = [
        cartItem('a', quantity: 2),
        cartItem('b', quantity: 3),
        cartItem('c'),
      ];
      expect((await repo.mergeItems('alice', guest)).isSuccess, isTrue);
      expect((await repo.mergeItems('alice', guest)).isSuccess, isTrue);
      final cart = await repo.watchCart('alice').first;
      expect(cart.quantityOf('a'), 5);
      expect(cart.quantityOf('b'), 3);
      expect(cart.quantityOf('c'), 1);
      expect(cart.items, hasLength(3));
    });

    test('CartItemDto round-trips', () {
      final item = cartItem('a', quantity: 4, priceMinor: 1234);
      expect(CartItemDto.fromJson(CartItemDto.toJson(item)), item);
    });

    test('CartItemDto rejects invalid documents', () {
      final valid = CartItemDto.toJson(cartItem('a'));
      for (final broken in [
        {...valid, 'unitPriceMinor': 12.5},
        {...valid, 'quantity': 0},
        {...valid, 'imageUrl': 'http://x.com/a.jpg'},
        {...valid}..remove('productId'),
      ]) {
        expect(CartItemDto.fromJson(broken), isNull, reason: '$broken');
      }
      expect(
        CartItemDto.fromJson({...valid, 'quantity': 500})!.quantity,
        CartItem.maxQuantity,
      );
    });
  });

  group('FirestoreFavoritesRepository', () {
    late FirestoreFavoritesRepository repo;
    setUp(
      () => repo = FirestoreFavoritesRepository(
        firestore: firestore,
        failureMapper: mapper,
      ),
    );

    test('keeps the legacy document shape and path', () async {
      await repo.add('alice', product('p1', oldPriceMinor: 3000));
      final data =
          (await firestore
                  .collection('favorites')
                  .doc('alice')
                  .collection('userFavorites')
                  .doc('p1')
                  .get())
              .data()!;
      expect(data['id'], 'p1');
      expect(data['price'], 25); // EGP, like v1.0.0 documents
      expect(data['oldPrice'], 30);
      expect(data['addedAt'], isNotNull);
    });

    test('merging leaves what is there alone', () async {
      await repo.add('alice', product('p1'));
      final before = await firestore.favoritesOf('alice').doc('p1').get();
      final result = await repo.addAll('alice', [product('p1'), product('p2')]);
      expect(result.isSuccess, isTrue);
      final after = await firestore.favoritesOf('alice').get();
      expect(after.docs.map((d) => d.id), unorderedEquals(['p1', 'p2']));
      expect(
        after.docs.firstWhere((d) => d.id == 'p1')['addedAt'],
        before['addedAt'],
      );
    });

    test('reads legacy documents without addedAt, newest first', () async {
      await firestore.favoritesOf('alice').doc('old').set({
        'id': 'old',
        'name': 'قديم',
        'price': 10.0,
        'oldPrice': 12.0,
        'rating': 4.0,
        'imageUrl': 'https://a.com/old.jpg',
      });
      await firestore.favoritesOf('alice').doc('new').set({
        'id': 'new',
        'name': 'جديد',
        'price': 5,
        'imageUrl': 'https://a.com/new.jpg',
        'addedAt': Timestamp.now(),
      });
      final favorites = await repo.watchFavorites('alice').first;
      expect(favorites.map((p) => p.id), containsAll(['old', 'new']));
      expect(
        favorites.firstWhere((p) => p.id == 'old').price,
        const Money(1000),
      );
    });

    test('remove deletes the document', () async {
      await repo.add('alice', product('p1'));
      await repo.remove('alice', 'p1');
      expect(await repo.watchFavorites('alice').first, isEmpty);
    });
  });

  group('FirebaseAuthRepository', () {
    late MockFirebaseAuth auth;
    late FirebaseAuthRepository repo;

    FirebaseAuthRepository build(MockFirebaseAuth auth) =>
        FirebaseAuthRepository(
          auth: auth,
          firestore: firestore,
          purger: UserDataPurger(firestore),
          failureMapper: mapper,
          crashReporter: RecordingCrashReporter(),
        );

    setUp(() {
      auth = MockFirebaseAuth();
      repo = build(auth);
    });

    test(
      'sign-up creates the account and the v1-compatible profile document',
      () async {
        final result = await repo.signUp(
          firstName: ' Sara ',
          lastName: 'Ali',
          email: ' sara@example.com ',
          password: 'abcd1234',
        );
        final user = (result as Success<AppUser>).value;
        final profile = (await firestore.userDoc(user.uid).get()).data()!;
        expect(profile['uId'], user.uid);
        expect(profile['fName'], 'Sara');
        expect(profile['lName'], 'Ali');
        expect(profile['email'], 'sara@example.com');
        expect(profile['createdAt'], isNotNull);
      },
    );

    test('sign-in succeeds even without a profile document (H-01)', () async {
      final signedUp = MockUser(uid: 'u1', email: 'a@b.co');
      repo = build(MockFirebaseAuth(mockUser: signedUp));
      final result = await repo.signIn(email: 'a@b.co', password: 'whatever');
      expect(result, isA<Success<AppUser>>());
    });

    test('maps auth exceptions to typed failures', () async {
      whenCalling(
        Invocation.method(#signInWithEmailAndPassword, null),
      ).on(auth).thenThrow(FirebaseAuthException(code: 'wrong-password'));
      final result = await repo.signIn(email: 'a@b.co', password: 'bad');
      expect(
        (result as Err<AppUser>).failure,
        const AuthFailure(AuthFailureCode.invalidCredentials),
      );
    });

    test('password reset hides whether the account exists', () async {
      whenCalling(
        Invocation.method(#sendPasswordResetEmail, null),
      ).on(auth).thenThrow(FirebaseAuthException(code: 'user-not-found'));
      expect(
        await repo.sendPasswordResetEmail('nobody@example.com'),
        isA<Success<void>>(),
      );
    });

    test('account deletion purges cart, favorites and profile', () async {
      final user = MockUser(uid: 'u1', email: 'a@b.co');
      final signedIn = MockFirebaseAuth(mockUser: user, signedIn: true);
      repo = build(signedIn);
      await firestore.userDoc('u1').set({'uId': 'u1'});
      await firestore.cartItemsOf('u1').doc('a').set({'x': 1});
      await firestore.favoritesOf('u1').doc('b').set({'x': 1});
      await firestore.cartItemsOf('other').doc('keep').set({'x': 1});

      final result = await repo.deleteAccount(password: 'secret');

      expect(result, isA<Success<void>>());
      expect((await firestore.userDoc('u1').get()).exists, isFalse);
      expect((await firestore.cartItemsOf('u1').get()).docs, isEmpty);
      expect((await firestore.favoritesOf('u1').get()).docs, isEmpty);
      expect((await firestore.cartItemsOf('other').get()).docs, hasLength(1));
    });

    test('profile stream maps the document and updates names', () async {
      final profiles = FirestoreProfileRepository(
        firestore: firestore,
        failureMapper: mapper,
      );
      await firestore.userDoc('u1').set({
        'uId': 'u1',
        'fName': 'A',
        'lName': 'B',
        'email': 'a@b.co',
      });
      await profiles.updateName(
        uid: 'u1',
        firstName: ' Sara ',
        lastName: 'Ali',
      );
      final profile = await profiles.watchProfile('u1').first;
      expect(profile?.fullName, 'Sara Ali');
      expect(await profiles.watchProfile('missing').first, isNull);
    });
  });
}
