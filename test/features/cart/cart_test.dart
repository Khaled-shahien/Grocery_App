import 'package:flutter_test/flutter_test.dart';
import 'package:grocery_app/core/error/failure.dart';
import 'package:grocery_app/core/money/money.dart';
import 'package:grocery_app/features/auth/presentation/session/session_cubit.dart';
import 'package:grocery_app/features/cart/domain/entities/cart.dart';
import 'package:grocery_app/features/cart/presentation/cubit/cart_cubit.dart';

import '../../helpers/builders.dart';
import '../../helpers/fake_repositories.dart';
import '../../helpers/fakes.dart';

Future<void> settle() => Future<void>.delayed(Duration.zero);

void main() {
  group('Cart entity', () {
    test('subtotal and unit count are exact integer sums', () {
      final cart = Cart([
        cartItem('a', quantity: 3, priceMinor: 1999),
        cartItem('b', quantity: 2, priceMinor: 1),
      ]);
      expect(cart.subtotal, const Money(5999));
      expect(cart.unitCount, 5);
      expect(cart.quantityOf('a'), 3);
      expect(cart.quantityOf('zzz'), 0);
    });

    test('quantity is clamped to 1..99', () {
      final item = cartItem('a');
      expect(item.copyWith(quantity: 0).quantity, 1);
      expect(item.copyWith(quantity: 500).quantity, 99);
      expect(item.copyWith(quantity: 99).canIncrement, isFalse);
    });

    test('localized name falls back to Arabic', () {
      final item = CartItem.fromProduct(
        product('a', name: 'تفاح', nameEn: 'Apple'),
      );
      expect(item.localizedName('en'), 'Apple');
      expect(item.localizedName('ar'), 'تفاح');
      expect(cartItem('b').localizedName('en'), 'منتج b');
    });
  });

  group('CartCubit', () {
    late FakeAuthRepository auth;
    late FakeCartRepository repo;
    late SessionCubit session;
    late RecordingAnalytics analytics;
    late CartCubit cubit;

    setUp(() async {
      auth = FakeAuthRepository();
      repo = FakeCartRepository();
      analytics = RecordingAnalytics();
      session = SessionCubit(
        authRepository: auth,
        profileRepository: FakeProfileRepository(),
        crashReporter: RecordingCrashReporter(),
        analytics: analytics,
      );
      cubit = CartCubit(
        repository: repo,
        session: session,
        analytics: analytics,
      );
    });

    tearDown(() async {
      await cubit.close();
      await session.close();
      await auth.dispose();
    });

    Future<void> signIn([String uid = 'alice']) async {
      auth.emitUser(uid == 'alice' ? alice : bob);
      await settle();
      await settle();
    }

    test(
      'is signed out until a user signs in, then loads their cart',
      () async {
        expect(cubit.state.status, CartStatus.signedOut);
        repo.seed('alice', [cartItem('a', quantity: 2)]);
        await signIn();
        expect(cubit.state.status, CartStatus.ready);
        expect(cubit.state.cart.quantityOf('a'), 2);
      },
    );

    test('adding increments existing lines and persists', () async {
      await signIn();
      expect(cubit.add(product('a')), AddToCartOutcome.added);
      expect(cubit.state.cart.quantityOf('a'), 1); // optimistic
      cubit.add(product('a'));
      await settle();
      expect(repo.itemsOf('alice').single.quantity, 2);
      expect(analytics.events, ['add_to_cart:a', 'add_to_cart:a']);
    });

    test('refuses to go above the per-line limit', () async {
      repo.seed('alice', [cartItem('a', quantity: CartItem.maxQuantity)]);
      await signIn();
      expect(cubit.add(product('a')), AddToCartOutcome.limitReached);
      expect(repo.writes, 0);
    });

    test('setQuantity, remove and undo', () async {
      repo.seed('alice', [cartItem('a', quantity: 2), cartItem('b')]);
      await signIn();
      cubit.setQuantity('a', 5);
      await settle();
      expect(repo.itemsOf('alice').first.quantity, 5);

      final removed = cubit.remove('b');
      expect(cubit.state.cart.itemFor('b'), isNull);
      await settle();
      expect(repo.itemsOf('alice').map((i) => i.productId), ['a']);

      cubit.restore(removed!);
      await settle();
      expect(cubit.state.cart.quantityOf('b'), 1);
    });

    test('rejected writes roll back and surface a sync failure', () async {
      await signIn();
      repo.failWrites = const PermissionFailure();
      cubit.add(product('a'));
      expect(cubit.state.cart.quantityOf('a'), 1); // optimistic
      await settle();
      await settle();
      expect(cubit.state.cart.quantityOf('a'), 0); // rolled back by stream
      expect(cubit.state.syncFailure, const PermissionFailure());
      expect(cubit.state.syncFailureCount, 1);
    });

    test(
      'signing out clears the cart; another user sees only theirs',
      () async {
        repo
          ..seed('alice', [cartItem('a')])
          ..seed('bob', [cartItem('b')]);
        await signIn();
        expect(cubit.state.cart.quantityOf('a'), 1);

        auth.emitUser(null);
        await settle();
        expect(cubit.state.status, CartStatus.signedOut);
        expect(cubit.state.cart.isEmpty, isTrue);
        expect(cubit.add(product('x')), AddToCartOutcome.signedOut);

        await signIn('bob');
        expect(cubit.state.cart.items.map((i) => i.productId), ['b']);
      },
    );
  });
}
