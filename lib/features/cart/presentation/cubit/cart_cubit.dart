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

enum CartStatus { loading, ready, failure }

class CartState extends Equatable {
  const CartState({
    required this.status,
    this.cart = const Cart.empty(),
    this.ticked = const {},
    this.failure,
    this.syncFailure,
    this.syncFailureCount = 0,
    this.movedToAccountCount = 0,
    this.waitingCount = 0,
  });

  final CartStatus status;
  final Cart cart;

  /// Products that are in the basket already. Only on this phone.
  final Set<String> ticked;

  /// Loading the cart failed.
  final Failure? failure;

  /// Latest failed write. [syncFailureCount] increases on every failure so
  /// listeners fire even when the same failure repeats.
  final Failure? syncFailure;
  final int syncFailureCount;

  /// Increases each time the cart kept on this phone has moved into an
  /// account.
  final int movedToAccountCount;

  /// Products collected without an account that could not be added to it yet.
  final int waitingCount;

  /// [failure] belongs to [status]: it stays until there is a new status.
  CartState copyWith({
    CartStatus? status,
    Cart? cart,
    Set<String>? ticked,
    Failure? failure,
    int? movedToAccountCount,
    int? waitingCount,
  }) {
    return CartState(
      status: status ?? this.status,
      cart: cart ?? this.cart,
      ticked: ticked ?? this.ticked,
      failure: status == null ? this.failure : failure,
      syncFailure: syncFailure,
      syncFailureCount: syncFailureCount,
      movedToAccountCount: movedToAccountCount ?? this.movedToAccountCount,
      waitingCount: waitingCount ?? this.waitingCount,
    );
  }

  CartState withSyncFailure(Failure failure) => CartState(
    status: status,
    cart: cart,
    ticked: ticked,
    failure: this.failure,
    syncFailure: failure,
    syncFailureCount: syncFailureCount + 1,
    movedToAccountCount: movedToAccountCount,
    waitingCount: waitingCount,
  );

  @override
  List<Object?> get props => [
    status,
    cart,
    ticked,
    failure,
    syncFailure,
    syncFailureCount,
    movedToAccountCount,
    waitingCount,
  ];
}

/// `notReady`: the cart is still loading; adding now could overwrite the
/// stored quantity with a stale one.
enum AddToCartOutcome { added, limitReached, notReady }

/// The cart: on the phone for someone without an account, and synced with
/// Firestore for someone signed in.
///
/// Updates are optimistic: state changes immediately and Firestore's
/// latency compensation keeps the live stream consistent. A rejected write
/// is reverted by the stream and reported via [CartState.syncFailure].
class CartCubit extends Cubit<CartState> {
  CartCubit({
    required CartRepository repository,
    required CartPhoneStore phoneStore,
    required SessionCubit session,
    required AnalyticsService analytics,
  }) : _repository = repository,
       _phone = phoneStore,
       _analytics = analytics,
       super(const CartState(status: CartStatus.loading)) {
    _onSession(session.state);
    _sessionSubscription = session.stream.listen(_onSession);
  }

  final CartRepository _repository;
  final CartPhoneStore _phone;
  final AnalyticsService _analytics;
  late final StreamSubscription<SessionState> _sessionSubscription;
  StreamSubscription<Cart>? _cartSubscription;

  /// Null for a guest.
  String? _uid;
  bool _sessionKnown = false;

  /// The products in the last cart that came from the account.
  Set<String> _storedIds = const {};

  /// Accounts with a move under way. One of them can hang for as long as its
  /// owner is signed out, and must not hold up the others.
  final _moving = <String>{};

  void _onSession(SessionState session) {
    if (session.status == SessionStatus.unknown) return;
    final uid = session.uid;
    if (_sessionKnown && uid == _uid) return;
    // Ticks belong to the list of the person who leaves. A guest who signs
    // in goes on with the same list.
    if (_uid != null) unawaited(_phone.writeTicked(const {}));
    _sessionKnown = true;
    _uid = uid;
    unawaited(_cartSubscription?.cancel());
    _cartSubscription = null;
    if (uid == null) {
      emit(
        CartState(
          status: CartStatus.ready,
          cart: _phone.readGuestCart(),
          ticked: _phone.readTicked(),
        ),
      );
    } else {
      _subscribe(uid);
      unawaited(moveGuestCart());
    }
  }

  void _subscribe(String uid) {
    unawaited(_cartSubscription?.cancel());
    _storedIds = const {};
    emit(
      CartState(
        status: CartStatus.loading,
        ticked: _phone.readTicked(),
        syncFailureCount: state.syncFailureCount,
        movedToAccountCount: state.movedToAccountCount,
        waitingCount: state.waitingCount,
      ),
    );
    _cartSubscription = _repository
        .watchCart(uid)
        .listen(
          _onCart,
          onError: (Object error) => emit(
            state.copyWith(
              status: CartStatus.failure,
              failure: error is Failure ? error : const UnknownFailure(),
            ),
          ),
        );
  }

  void _onCart(Cart cart) {
    final productIds = {for (final item in cart.items) item.productId};
    // Compared with what came before, not with the state: that can be ahead,
    // with a product that was added a moment ago.
    final gone = _storedIds.difference(productIds);
    _storedIds = productIds;
    emit(state.copyWith(status: CartStatus.ready, cart: cart));
    // Taken away on another phone. Added again some day, it is not in the
    // basket yet.
    if (gone.isNotEmpty) _setTicked(state.ticked.difference(gone));
  }

  /// Puts what was collected without an account into the account.
  ///
  /// From here on it waits for this account only, so that it cannot end up in
  /// the one that signs in next. It leaves the phone once the server has
  /// everything; until then, the next connection or start tries again.
  Future<void> moveGuestCart() async {
    final uid = _uid;
    if (uid == null || !_moving.add(uid)) return;
    final guest = _phone.readGuestCart();
    if (!guest.isEmpty) {
      // In this order: stopped in between, the products are there twice and
      // merge into one, instead of nowhere.
      unawaited(
        _phone.writeWaiting(uid, _phone.readWaiting(uid).mergedWith(guest)),
      );
      unawaited(_phone.writeGuestCart(const Cart.empty()));
    }
    final waiting = _phone.readWaiting(uid);
    if (waiting.isEmpty) {
      _moving.remove(uid);
      return;
    }
    final result = await _repository.mergeItems(uid, waiting.items);
    if (result.isSuccess) {
      unawaited(_phone.writeWaiting(uid, const Cart.empty()));
    }
    _moving.remove(uid);
    if (isClosed || _uid != uid) return;
    switch (result) {
      case Success():
        emit(
          state.copyWith(
            movedToAccountCount: state.movedToAccountCount + 1,
            waitingCount: 0,
          ),
        );
      case Err(:final failure):
        emit(state.copyWith(waitingCount: waiting.items.length));
        // Without a connection it simply waits, and the cart says so.
        if (failure is! NetworkFailure) emit(state.withSyncFailure(failure));
    }
  }

  /// Re-subscribes after a load failure.
  void retry() {
    if (_uid case final uid?) {
      _subscribe(uid);
      unawaited(moveGuestCart());
    }
  }

  AddToCartOutcome add(Product product) {
    if (state.status != CartStatus.ready) return AddToCartOutcome.notReady;
    final quantity = state.cart.quantityOf(product.id);
    if (quantity >= CartItem.maxQuantity) return AddToCartOutcome.limitReached;

    // One more is needed, so the product is not done any more.
    _setTicked({...state.ticked}..remove(product.id));
    // Refresh the snapshot (name/price/image) from the latest product data.
    _put(CartItem.fromProduct(product, quantity: quantity + 1));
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
    final current = state.cart.itemFor(productId);
    if (current == null) return;
    final item = current.copyWith(quantity: quantity);
    if (item != current) _put(item);
  }

  /// Removes a line. Returns what "Undo" should do, or null when there was
  /// nothing to remove.
  void Function()? remove(String productId) => _removeAll({productId});

  /// Removes everything that is ticked, at the end of the shopping.
  void Function()? removeTicked() => _removeAll(state.ticked);

  void Function()? _removeAll(Set<String> productIds) {
    final removed = [
      for (final item in state.cart.items)
        if (productIds.contains(item.productId)) item,
    ];
    if (removed.isEmpty) return null;
    final uid = _uid;
    final ticked = state.ticked;
    _showCart(
      Cart([
        for (final item in state.cart.items)
          if (!productIds.contains(item.productId)) item,
      ]),
    );
    _setTicked(ticked.difference(productIds));
    for (final item in removed) {
      if (uid == null) {
        _saveGuestCart();
      } else {
        _write(_repository.removeItem(uid, item.productId));
      }
      unawaited(_analytics.logRemoveFromCart(productId: item.productId));
    }
    return () {
      // The notice can outlive the session: never into someone else's cart.
      if (isClosed || _uid != uid) return;
      removed.forEach(_put);
      _setTicked({...state.ticked, ...ticked.intersection(productIds)});
    };
  }

  /// Ticks a product off the list, or back on.
  void toggleTicked(String productId) {
    final ticked = {...state.ticked};
    if (!ticked.remove(productId)) ticked.add(productId);
    _setTicked(ticked);
  }

  void _setTicked(Set<String> ticked) {
    if (ticked.length == state.ticked.length &&
        ticked.containsAll(state.ticked)) {
      return;
    }
    emit(state.copyWith(ticked: ticked));
    unawaited(_phone.writeTicked(ticked));
  }

  void _put(CartItem item) {
    final items = [...state.cart.items];
    final index = items.indexWhere((i) => i.productId == item.productId);
    index == -1 ? items.add(item) : items[index] = item;
    _showCart(Cart(items));
    if (_uid case final uid?) {
      _write(_repository.putItem(uid, item));
    } else {
      _saveGuestCart();
    }
  }

  void _showCart(Cart cart) => emit(state.copyWith(cart: cart));

  void _saveGuestCart() => unawaited(_phone.writeGuestCart(state.cart));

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
  Future<void> close() {
    unawaited(_sessionSubscription.cancel());
    unawaited(_cartSubscription?.cancel());
    return super.close();
  }
}
