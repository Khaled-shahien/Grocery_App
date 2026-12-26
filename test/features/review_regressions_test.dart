// Regression tests for issues found in the independent review.
import 'package:flutter_test/flutter_test.dart';
import 'package:grocery_app/core/error/failure.dart';
import 'package:grocery_app/core/error/result.dart';
import 'package:grocery_app/core/presentation/load_state.dart';
import 'package:grocery_app/features/auth/presentation/session/session_cubit.dart';
import 'package:grocery_app/features/cart/domain/entities/cart.dart';
import 'package:grocery_app/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:grocery_app/features/catalog/data/dtos/catalog_response_dto.dart';
import 'package:grocery_app/features/catalog/data/dtos/product_dto.dart';

import '../helpers/builders.dart';
import '../helpers/fake_repositories.dart';
import '../helpers/fakes.dart';

class _ThrowingLoadCubit extends LoadCubit<int> {
  @override
  Future<Result<int>> fetch({required bool forceRefresh}) =>
      Future.error(StateError('boom'));
}

/// Cart store whose stream never emits, so the cart stays `loading`.
class _NeverLoadsCarts extends FakeCartRepository {
  @override
  Stream<Cart> watchCart(String uid) => const Stream<Cart>.empty();
}

Future<void> settle() => Future<void>.delayed(Duration.zero);

void main() {
  const base = {'id': 'p', 'name': 'x', 'imageUrl': 'https://a.com/i.jpg'};

  test('non-finite or out-of-range prices are rejected, not thrown', () {
    for (final price in <Object>['NaN', 'Infinity', '1e400', 1e20, 2000000]) {
      expect(
        ProductDto.tryParse({...base, 'price': price}),
        isNull,
        reason: '$price',
      );
    }
    expect(
      ProductDto.tryParse({
        ...base,
        'price': 10,
        'oldPrice': 'Infinity',
      })!.oldPrice,
      isNull,
    );
  });

  test('fields over the Firestore rules limits are rejected or dropped', () {
    expect(
      ProductDto.tryParse({...base, 'price': 1, 'name': 'n' * 201}),
      isNull,
    );
    final dto = ProductDto.tryParse({
      ...base,
      'price': 1,
      'unit': 'u' * 21,
      'nameEn': 'e' * 201,
    })!;
    expect(dto.unit, isNull);
    expect(dto.nameEn, isNull);
  });

  test('one malicious catalog item no longer breaks the catalog', () {
    final catalog = CatalogResponseDto.fromJson({
      'categories': {
        'fruits': [
          {...base, 'price': 'Infinity'},
          {...base, 'id': 'ok', 'price': 5},
        ],
      },
    }).toEntity();
    expect(catalog.productsIn('fruits').single.id, 'ok');
  });

  test('a throwing fetch ends in failure instead of loading forever', () async {
    final cubit = _ThrowingLoadCubit();
    await cubit.ensureLoaded();
    expect(cubit.state.status, LoadStatus.failure);
    expect(cubit.state.failure, const UnknownFailure());
  });

  group('cart and session races', () {
    late FakeAuthRepository auth;
    late FakeCartRepository carts;
    late SessionCubit session;
    late CartCubit cart;

    setUp(() {
      auth = FakeAuthRepository();
      carts = FakeCartRepository();
      session = SessionCubit(
        authRepository: auth,
        profileRepository: FakeProfileRepository(),
        crashReporter: RecordingCrashReporter(),
      );
      cart = CartCubit(
        repository: carts,
        phoneStore: FakeCartPhoneStore(),
        session: session,
        analytics: RecordingAnalytics(),
      );
    });

    tearDown(() async {
      await cart.close();
      await session.close();
      await auth.dispose();
    });

    test(
      'adding before the cart loaded does not overwrite quantities',
      () async {
        final slow = _NeverLoadsCarts();
        final slowCart = CartCubit(
          repository: slow,
          phoneStore: FakeCartPhoneStore(),
          session: session,
          analytics: RecordingAnalytics(),
        );
        addTearDown(slowCart.close);
        auth.emitUser(alice);
        await settle();
        expect(slowCart.state.status, CartStatus.loading);
        expect(slowCart.add(product('a')), AddToCartOutcome.notReady);
        expect(slow.writes, 0);
      },
    );

    test(
      'a failed write from a previous account is not shown to the next',
      () async {
        auth.emitUser(alice);
        await settle();
        await settle();
        carts.failWrites = const PermissionFailure();
        cart.add(product('a'));
        auth.emitUser(null); // sign out before the write result arrives
        await settle();
        await settle();
        expect(cart.state.syncFailureCount, 0);
      },
    );

    test('refreshUser does not resurrect a signed-out session', () async {
      auth.emitUser(alice);
      await settle();
      final refresh = session.refreshUser();
      auth.emitUser(null);
      await refresh;
      await settle();
      expect(session.state.status, SessionStatus.unauthenticated);
    });
  });
}
