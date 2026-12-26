import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:grocery_app/core/error/failure.dart';
import 'package:grocery_app/features/auth/presentation/session/session_cubit.dart';
import 'package:grocery_app/features/cart/domain/entities/cart.dart';
import 'package:grocery_app/features/cart/presentation/cubit/cart_cubit.dart';

import '../../helpers/builders.dart';
import '../../helpers/fake_repositories.dart';
import '../../helpers/fakes.dart';

Future<void> settle() => Future<void>.delayed(Duration.zero);

void main() {
  group('Cart entity', () {
    test('two carts become one with the larger quantities', () {
      final both = Cart([
        cartItem('a', quantity: 2),
        cartItem('b', quantity: 5),
      ]).mergedWith(Cart([cartItem('b', quantity: 3), cartItem('c')]));
      expect(
        {for (final item in both.items) item.productId: item.quantity},
        {'a': 2, 'b': 5, 'c': 1},
      );
      expect(both.unitCount, 8);
      expect(both.mergedWith(both), both);
    });

    test('quantity is clamped to 1..99', () {
      final item = cartItem('a');
      expect(item.copyWith(quantity: 0).quantity, 1);
      expect(item.copyWith(quantity: 500).quantity, 99);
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
    late FakeCartPhoneStore phone;
    late CartCubit cubit;

    setUp(() async {
      auth = FakeAuthRepository();
      repo = FakeCartRepository();
      analytics = RecordingAnalytics();
      session = SessionCubit(
        authRepository: auth,
        profileRepository: FakeProfileRepository(),
        crashReporter: RecordingCrashReporter(),
      );
      phone = FakeCartPhoneStore();
      cubit = CartCubit(
        repository: repo,
        phoneStore: phone,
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

    Future<void> asGuest() async {
      auth.emitUser(null);
      await settle();
    }

    test('loads the cart of the account that signs in', () async {
      expect(cubit.state.status, CartStatus.loading);
      repo.seed('alice', [cartItem('a', quantity: 2)]);
      await signIn();
      expect(cubit.state.status, CartStatus.ready);
      expect(cubit.state.cart.quantityOf('a'), 2);
    });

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

      final undo = cubit.remove('b');
      expect(cubit.state.cart.itemFor('b'), isNull);
      await settle();
      expect(repo.itemsOf('alice').map((i) => i.productId), ['a']);

      undo!();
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

    test('signing out empties the cart; another user sees theirs', () async {
      repo
        ..seed('alice', [cartItem('a')])
        ..seed('bob', [cartItem('b')]);
      await signIn();
      expect(cubit.state.cart.quantityOf('a'), 1);

      await asGuest();
      expect(cubit.state.status, CartStatus.ready);
      expect(cubit.state.cart.isEmpty, isTrue);

      await signIn('bob');
      expect(cubit.state.cart.items.map((i) => i.productId), ['b']);
    });

    test('an undo from before signing out touches nobody else', () async {
      repo.seed('alice', [cartItem('a')]);
      await signIn();
      final undo = cubit.remove('a')!;
      await settle();

      await asGuest();
      undo();
      await settle();
      expect(cubit.state.cart.isEmpty, isTrue);
      expect(phone.guestCart.isEmpty, isTrue);

      await signIn('bob');
      undo();
      await settle();
      expect(repo.itemsOf('bob'), isEmpty);
    });

    group('without an account', () {
      test('the cart is kept on the phone', () async {
        await asGuest();
        cubit
          ..add(product('a'))
          ..add(product('a'))
          ..add(product('b'));
        expect(phone.guestCart.quantityOf('a'), 2);
        cubit.remove('b');
        expect(phone.guestCart.items.map((i) => i.productId), ['a']);
        expect(repo.writes, 0);

        // The next start.
        final next = CartCubit(
          repository: repo,
          phoneStore: phone,
          session: session,
          analytics: analytics,
        );
        addTearDown(next.close);
        expect(next.state.status, CartStatus.ready);
        expect(next.state.cart.quantityOf('a'), 2);
      });

      test('signing in moves it into the account, keeping both', () async {
        repo.seed('alice', [cartItem('a', quantity: 5), cartItem('c')]);
        await asGuest();
        cubit
          ..add(product('a'))
          ..add(product('b'))
          ..add(product('b'));

        await signIn();
        await settle();
        expect(cubit.state.cart.quantityOf('a'), 5); // the larger one
        expect(cubit.state.cart.quantityOf('b'), 2);
        expect(cubit.state.cart.quantityOf('c'), 1);
        expect(cubit.state.movedToAccountCount, 1);
        expect(phone.guestCart.isEmpty, isTrue);
      });

      test('stays on the phone until the server has it', () async {
        await asGuest();
        cubit.add(product('a'));
        repo.failWrites = const NetworkFailure();
        await signIn();
        await settle();
        expect(phone.waiting['alice']!.quantityOf('a'), 1);
        expect(cubit.state.movedToAccountCount, 0);
        // Waiting for a connection is no error, but the page can say it.
        expect(cubit.state.syncFailureCount, 0);
        expect(cubit.state.waitingCount, 1);

        repo.failWrites = null;
        await cubit.moveGuestCart();
        await settle();
        expect(cubit.state.cart.quantityOf('a'), 1);
        expect(cubit.state.waitingCount, 0);
        expect(phone.waiting['alice']!.isEmpty, isTrue);
      });

      test('a refused move is reported and loses nothing', () async {
        await asGuest();
        cubit.add(product('a'));
        repo.failWrites = const PermissionFailure();
        await signIn();
        await settle();
        expect(cubit.state.syncFailureCount, 1);
        expect(phone.waiting['alice']!.quantityOf('a'), 1);
      });
    });

    group('a move that has to wait', () {
      setUp(() async {
        await asGuest();
        cubit.add(product('milk'));
        repo.failWrites = const NetworkFailure();
        await signIn();
        repo.failWrites = null;
      });

      test('is for the account it was started for, and no other', () async {
        await asGuest();
        expect(cubit.state.cart.isEmpty, isTrue, reason: 'as promised');

        await signIn('bob');
        await settle();
        expect(repo.itemsOf('bob'), isEmpty);

        await asGuest();
        await signIn();
        await settle();
        expect(repo.itemsOf('alice').single.productId, 'milk');
        expect(cubit.state.cart.quantityOf('milk'), 1);
      });

      test('does not swallow what the next guest collects', () async {
        await asGuest();
        cubit.add(product('bread'));
        await signIn();
        await settle();
        expect(
          repo.itemsOf('alice').map((item) => item.productId),
          unorderedEquals(['milk', 'bread']),
        );
      });
    });

    test('a move that hangs does not block the next account', () async {
      await asGuest();
      cubit.add(product('milk'));
      final gate = repo.mergeGate = Completer<void>();
      await signIn();
      await asGuest();
      cubit.add(product('bread'));
      repo.mergeGate = null;
      await signIn('bob');
      await settle();
      expect(repo.itemsOf('bob').single.productId, 'bread');

      gate.complete();
      await settle();
      await settle();
      expect(repo.itemsOf('alice').single.productId, 'milk');
      expect(repo.itemsOf('bob').single.productId, 'bread');
      expect(cubit.state.movedToAccountCount, 1);
    });

    test('a broken stream stays a failure when the cart is changed', () async {
      await signIn();
      cubit
        ..add(product('a'))
        ..add(product('b'));
      await settle();
      repo.failStream('alice', const PermissionFailure());
      await settle();
      expect(cubit.state.status, CartStatus.failure);

      final undo = cubit.remove('a')!;
      expect(cubit.state.failure, const PermissionFailure());
      undo();
      expect(cubit.state.failure, const PermissionFailure());
    });

    group('ticking off', () {
      test('is remembered on the phone and can be taken back', () async {
        await asGuest();
        cubit
          ..add(product('a'))
          ..add(product('b'))
          ..toggleTicked('a');
        expect(cubit.state.ticked, {'a'});
        expect(phone.ticked, {'a'});
        cubit.toggleTicked('a');
        expect(phone.ticked, isEmpty);
      });

      test('adding more of a product puts it back on the list', () async {
        await asGuest();
        cubit
          ..add(product('a'))
          ..toggleTicked('a')
          ..add(product('a'));
        expect(cubit.state.ticked, isEmpty);
      });

      test('finishing clears what is ticked, and undo restores it', () async {
        await signIn();
        cubit
          ..add(product('a'))
          ..add(product('b'))
          ..add(product('b'))
          ..add(product('c'))
          ..toggleTicked('a')
          ..toggleTicked('b');
        await settle();

        final undo = cubit.removeTicked()!;
        await settle();
        expect(repo.itemsOf('alice').map((i) => i.productId), ['c']);
        expect(cubit.state.ticked, isEmpty);

        undo();
        await settle();
        expect(cubit.state.cart.quantityOf('b'), 2);
        expect(cubit.state.ticked, {'a', 'b'});
        expect(repo.itemsOf('alice'), hasLength(3));
      });

      test('nothing ticked: nothing to finish', () async {
        await asGuest();
        cubit.add(product('a'));
        expect(cubit.removeTicked(), isNull);
      });

      test('a guest who signs in keeps the ticks', () async {
        await asGuest();
        cubit
          ..add(product('a'))
          ..toggleTicked('a');
        await signIn();
        await settle();
        expect(cubit.state.ticked, {'a'});
      });

      test('goes when another phone takes the product away', () async {
        repo.seed('alice', [cartItem('a'), cartItem('b')]);
        await signIn();
        cubit
          ..toggleTicked('a')
          ..toggleTicked('b');
        repo.seed('alice', [cartItem('b')]);
        await settle();
        expect(cubit.state.ticked, {'b'});
        expect(phone.ticked, {'b'});

        repo.seed('alice', [cartItem('a'), cartItem('b')]);
        await settle();
        expect(cubit.state.ticked, {'b'});
      });

      test('ticks do not outlive the account they belong to', () async {
        await signIn();
        cubit
          ..add(product('a'))
          ..toggleTicked('a');
        await settle();
        await asGuest();
        expect(cubit.state.ticked, isEmpty);
        expect(phone.ticked, isEmpty);
      });
    });
  });
}
