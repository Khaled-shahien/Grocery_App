import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:grocery_app/core/error/failure.dart';
import 'package:grocery_app/core/error/result.dart';
import 'package:grocery_app/core/observability/analytics.dart';
import 'package:grocery_app/features/auth/presentation/session/session_cubit.dart';
import 'package:grocery_app/features/cart/domain/entities/cart.dart';
import 'package:grocery_app/features/cart/domain/repositories/cart_repository.dart';
import 'package:grocery_app/features/catalog/domain/entities/product.dart';

enum CartStatus { signedOut, loading, ready, failure }

class CartState extends Equatable {
  const CartState({
    required this.status,
    this.cart = const Cart.empty(),
    this.failure,
    this.syncFailure,
    this.syncFailureCount = 0,
  });

  final CartStatus status;
  final Cart cart;

  /// Loading the cart failed.
  final Failure? failure;

  /// Latest failed write. [syncFailureCount] increases on every failure so
  /// listeners fire even when the same failure repeats.
  final Failure? syncFailure;
  final int syncFailureCount;

  CartState copyWith({CartStatus? status, Cart? cart, Failure? failure}) {
    return CartState(
      status: status ?? this.status,
      cart: cart ?? this.cart,
      failure: failure,
      syncFailure: syncFailure,
      syncFailureCount: syncFailureCount,
    );
  }

  CartState withSyncFailure(Failure failure) => CartState(
    status: status,
    cart: cart,
    failure: this.failure,
    syncFailure: failure,
    syncFailureCount: syncFailureCount + 1,
  );

  @override
  List<Object?> get props => [
    status,
    cart,
    failure,
    syncFailure,
    syncFailureCount,
  ];
}

/// `notReady`: the cart is still loading; adding now could overwrite the
/// stored quantity with a stale one.
enum AddToCartOutcome { added, limitReached, signedOut, notReady }

/// The signed-in user's cart, synced with Firestore.
///
/// Updates are optimistic: state changes immediately and Firestore's
/// latency compensation keeps the live stream consistent. A rejected write
/// is reverted by the stream and reported via [CartState.syncFailure].
class CartCubit extends Cubit<CartState> {
  CartCubit({
    required CartRepository repository,
    required SessionCubit session,
    required AnalyticsService analytics,
  }) : _repository = repository,
       _analytics = analytics,
       super(const CartState(status: CartStatus.signedOut)) {
    _onSession(session.state);
    _sessionSubscription = session.stream.listen(_onSession);
  }

  final CartRepository _repository;
  final AnalyticsService _analytics;
  late final StreamSubscription<SessionState> _sessionSubscription;
  StreamSubscription<Cart>? _cartSubscription;
  String? _uid;

  void _onSession(SessionState session) {
    final uid = session.uid;
    if (uid == _uid) return;
    _uid = uid;
    unawaited(_cartSubscription?.cancel());
    _cartSubscription = null;
    if (uid == null) {
      emit(const CartState(status: CartStatus.signedOut));
    } else {
      _subscribe(uid);
    }
  }

  void _subscribe(String uid) {
    unawaited(_cartSubscription?.cancel());
    emit(const CartState(status: CartStatus.loading));
    _cartSubscription = _repository
        .watchCart(uid)
        .listen(
          (cart) => emit(state.copyWith(status: CartStatus.ready, cart: cart)),
          onError: (Object error) => emit(
            state.copyWith(
              status: CartStatus.failure,
              failure: error is Failure ? error : const UnknownFailure(),
            ),
          ),
        );
  }

  /// Re-subscribes after a load failure.
  void retry() {
    if (_uid case final uid?) _subscribe(uid);
  }

  AddToCartOutcome add(Product product) {
    final uid = _uid;
    if (uid == null) return AddToCartOutcome.signedOut;
    if (state.status != CartStatus.ready) return AddToCartOutcome.notReady;
    final quantity = state.cart.quantityOf(product.id);
    if (quantity >= CartItem.maxQuantity) return AddToCartOutcome.limitReached;

    // Refresh the snapshot (name/price/image) from the latest product data.
    final item = CartItem.fromProduct(product, quantity: quantity + 1);
    _applyLocally(item);
    _write(_repository.putItem(uid, item));
    unawaited(
      _analytics.logAddToCart(
        productId: product.id,
        quantity: 1,
        unitPriceMinor: product.price.minor,
      ),
    );
    return AddToCartOutcome.added;
  }

  void setQuantity(String productId, int quantity) {
    final uid = _uid;
    final current = state.cart.itemFor(productId);
    if (uid == null || current == null) return;
    final item = current.copyWith(quantity: quantity);
    if (item == current) return;
    _applyLocally(item);
    _write(_repository.putItem(uid, item));
  }

  /// Removes a line and returns it so the UI can offer "Undo".
  CartItem? remove(String productId) {
    final uid = _uid;
    final current = state.cart.itemFor(productId);
    if (uid == null || current == null) return null;
    emit(
      state.copyWith(
        cart: Cart([
          for (final item in state.cart.items)
            if (item.productId != productId) item,
        ]),
      ),
    );
    _write(_repository.removeItem(uid, productId));
    unawaited(_analytics.logRemoveFromCart(productId: productId));
    return current;
  }

  void restore(CartItem item) {
    final uid = _uid;
    if (uid == null) return;
    _applyLocally(item);
    _write(_repository.putItem(uid, item));
  }

  void _applyLocally(CartItem item) {
    final items = [...state.cart.items];
    final index = items.indexWhere((i) => i.productId == item.productId);
    if (index == -1) {
      items.add(item);
    } else {
      items[index] = item;
    }
    emit(state.copyWith(cart: Cart(items)));
  }

  /// Writes are not awaited by the UI: offline, Firestore queues them and
  /// the future only completes once the server acknowledges.
  void _write(Future<Result<void>> write) {
    // Results for a previous account (sign-out or switch while the write
    // was queued) must not surface in the next session.
    final uid = _uid;
    unawaited(
      write.then((result) {
        if (result case Err(:final failure) when !isClosed && _uid == uid) {
          emit(state.withSyncFailure(failure));
        }
      }),
    );
  }

  @override
  Future<void> close() async {
    await _sessionSubscription.cancel();
    await _cartSubscription?.cancel();
    return super.close();
  }
}
