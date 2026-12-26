import 'dart:async';

import 'package:grocery_app/core/error/failure.dart';
import 'package:grocery_app/core/error/result.dart';
import 'package:grocery_app/features/auth/domain/entities/app_user.dart';
import 'package:grocery_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:grocery_app/features/cart/domain/entities/cart.dart';
import 'package:grocery_app/features/cart/domain/repositories/cart_repository.dart';
import 'package:grocery_app/features/catalog/domain/entities/product.dart';
import 'package:grocery_app/features/favorites/domain/favorites_repository.dart';

const alice = AppUser(
  uid: 'alice',
  email: 'alice@example.com',
  emailVerified: false,
);
const bob = AppUser(uid: 'bob', email: 'bob@example.com', emailVerified: true);

class FakeAuthRepository implements AuthRepository {
  final _users = StreamController<AppUser?>.broadcast();
  AppUser? _current;

  /// Next result for sign-in/up/reset; success by default.
  Failure? nextFailure;
  int signInCalls = 0;
  int signUpCalls = 0;
  String? deletedWithPassword;

  void emitUser(AppUser? user) {
    _current = user;
    _users.add(user);
  }

  void emitError(Object error) => _users.addError(error);

  Result<T> _result<T>(T value) {
    final failure = nextFailure;
    return failure == null ? Success(value) : Err(failure);
  }

  @override
  Stream<AppUser?> userChanges() => _users.stream;

  @override
  AppUser? get currentUser => _current;

  @override
  Future<Result<AppUser>> signIn({
    required String email,
    required String password,
  }) async {
    signInCalls++;
    final result = _result(alice);
    if (result.isSuccess) emitUser(alice);
    return result;
  }

  @override
  Future<Result<AppUser>> signUp({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
  }) async {
    signUpCalls++;
    return _result(alice);
  }

  @override
  Future<Result<void>> sendPasswordResetEmail(String email) async =>
      _result<void>(null);

  @override
  Future<Result<void>> sendEmailVerification() async => _result<void>(null);

  @override
  Future<Result<AppUser>> reloadUser() async =>
      _result(AppUser(uid: alice.uid, email: alice.email, emailVerified: true));

  @override
  Future<Result<void>> signOut() async {
    emitUser(null);
    return const Success(null);
  }

  @override
  Future<Result<void>> deleteAccount({required String password}) async {
    deletedWithPassword = password;
    return _result<void>(null);
  }

  Future<void> dispose() => _users.close();
}

class FakeProfileRepository implements ProfileRepository {
  final profiles = <String, StreamController<UserProfile?>>{};
  final updates = <String>[];

  StreamController<UserProfile?> controllerFor(String uid) =>
      profiles.putIfAbsent(uid, StreamController<UserProfile?>.broadcast);

  @override
  Stream<UserProfile?> watchProfile(String uid) => controllerFor(uid).stream;

  @override
  Future<Result<void>> updateName({
    required String uid,
    required String firstName,
    required String lastName,
  }) async {
    updates.add('$uid:$firstName $lastName');
    return const Success(null);
  }
}

/// In-memory cart store with a live stream per user, like Firestore.
class FakeCartRepository implements CartRepository {
  final _carts = <String, List<CartItem>>{};
  final _controllers = <String, StreamController<Cart>>{};
  Failure? failWrites;
  int writes = 0;

  /// When set, a merge waits for it, like one that Firestore has queued.
  Completer<void>? mergeGate;

  void failStream(String uid, Failure failure) =>
      _controllers[uid]!.addError(failure);

  void seed(String uid, List<CartItem> items) {
    _carts[uid] = [...items];
    _push(uid);
  }

  void _push(String uid) =>
      _controllers[uid]?.add(Cart(List.unmodifiable(_carts[uid] ?? const [])));

  @override
  Stream<Cart> watchCart(String uid) {
    // Lives as long as the fake (stored in _controllers).
    // ignore: close_sinks
    final controller = _controllers.putIfAbsent(
      uid,
      StreamController<Cart>.broadcast,
    );
    scheduleMicrotask(() => _push(uid));
    return controller.stream;
  }

  @override
  Future<Result<void>> putItem(String uid, CartItem item) async {
    writes++;
    if (failWrites case final failure?) {
      _push(uid); // server state wins, like a rejected Firestore write
      return Err(failure);
    }
    final items = _carts.putIfAbsent(uid, () => []);
    final index = items.indexWhere((i) => i.productId == item.productId);
    index == -1 ? items.add(item) : items[index] = item;
    _push(uid);
    return const Success(null);
  }

  @override
  Future<Result<void>> removeItem(String uid, String productId) async {
    writes++;
    if (failWrites case final failure?) {
      _push(uid);
      return Err(failure);
    }
    _carts[uid]?.removeWhere((i) => i.productId == productId);
    _push(uid);
    return const Success(null);
  }

  @override
  Future<Result<void>> mergeItems(String uid, List<CartItem> items) async {
    await mergeGate?.future;
    if (failWrites case final failure?) return Err(failure);
    final present = _carts.putIfAbsent(uid, () => []);
    for (final item in items) {
      final index = present.indexWhere((i) => i.productId == item.productId);
      if (index == -1) {
        present.add(item);
      } else if (item.quantity > present[index].quantity) {
        present[index] = item;
      }
    }
    _push(uid);
    return const Success(null);
  }

  List<CartItem> itemsOf(String uid) => _carts[uid] ?? const [];
}

/// What the cart keeps on the phone, in memory.
class FakeCartPhoneStore implements CartPhoneStore {
  Cart guestCart = const Cart.empty();
  Set<String> ticked = {};

  @override
  Cart readGuestCart() => guestCart;

  @override
  Future<void> writeGuestCart(Cart cart) async => guestCart = cart;

  final waiting = <String, Cart>{};

  @override
  Cart readWaiting(String uid) => waiting[uid] ?? const Cart.empty();

  @override
  Future<void> writeWaiting(String uid, Cart cart) async => waiting[uid] = cart;

  @override
  Set<String> readTicked() => ticked;

  @override
  Future<void> writeTicked(Set<String> productIds) async => ticked = productIds;
}

class FakeFavoritesRepository implements FavoritesRepository {
  final _favorites = <String, List<Product>>{};
  final _controllers = <String, StreamController<List<Product>>>{};
  Failure? failWrites;

  /// When set, a merge waits for it, like one that Firestore has queued.
  Completer<void>? mergeGate;

  void failStream(String uid, Failure failure) =>
      _controllers[uid]!.addError(failure);

  void _push(String uid) =>
      _controllers[uid]?.add(List.unmodifiable(_favorites[uid] ?? const []));

  @override
  Stream<List<Product>> watchFavorites(String uid) {
    // Lives as long as the fake (stored in _controllers).
    // ignore: close_sinks
    final controller = _controllers.putIfAbsent(
      uid,
      StreamController<List<Product>>.broadcast,
    );
    scheduleMicrotask(() => _push(uid));
    return controller.stream;
  }

  @override
  Future<Result<void>> add(String uid, Product product) async {
    if (failWrites case final failure?) {
      _push(uid);
      return Err(failure);
    }
    _favorites.putIfAbsent(uid, () => []).insert(0, product);
    _push(uid);
    return const Success(null);
  }

  @override
  Future<Result<void>> remove(String uid, String productId) async {
    if (failWrites case final failure?) {
      _push(uid);
      return Err(failure);
    }
    _favorites[uid]?.removeWhere((p) => p.id == productId);
    _push(uid);
    return const Success(null);
  }

  @override
  Future<Result<void>> addAll(String uid, List<Product> products) async {
    await mergeGate?.future;
    if (failWrites case final failure?) return Err(failure);
    final present = _favorites.putIfAbsent(uid, () => []);
    for (final product in products) {
      if (!present.any((p) => p.id == product.id)) present.insert(0, product);
    }
    _push(uid);
    return const Success(null);
  }

  List<Product> of(String uid) => _favorites[uid] ?? const [];
}

class FakeGuestFavoritesStore implements GuestFavoritesStore {
  List<Product> favorites = const [];

  @override
  List<Product> read() => favorites;

  @override
  Future<void> write(List<Product> favorites) async =>
      this.favorites = favorites;

  final waiting = <String, List<Product>>{};

  @override
  List<Product> readWaiting(String uid) => waiting[uid] ?? const [];

  @override
  Future<void> writeWaiting(String uid, List<Product> favorites) async =>
      waiting[uid] = favorites;
}
