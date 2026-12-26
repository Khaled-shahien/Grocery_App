import 'package:flutter_test/flutter_test.dart';
import 'package:grocery_app/core/error/failure.dart';
import 'package:grocery_app/features/auth/presentation/session/session_cubit.dart';
import 'package:grocery_app/features/favorites/presentation/cubit/favorites_cubit.dart';

import '../../helpers/builders.dart';
import '../../helpers/fake_repositories.dart';
import '../../helpers/fakes.dart';

Future<void> settle() => Future<void>.delayed(Duration.zero);

void main() {
  late FakeAuthRepository auth;
  late FakeFavoritesRepository repo;
  late FakeGuestFavoritesStore phone;
  late SessionCubit session;
  late RecordingAnalytics analytics;
  late FavoritesCubit cubit;

  setUp(() {
    auth = FakeAuthRepository();
    repo = FakeFavoritesRepository();
    phone = FakeGuestFavoritesStore();
    analytics = RecordingAnalytics();
    session = SessionCubit(
      authRepository: auth,
      profileRepository: FakeProfileRepository(),
      crashReporter: RecordingCrashReporter(),
    );
    cubit = FavoritesCubit(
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

  Future<void> signIn() async {
    auth.emitUser(alice);
    await settle();
    await settle();
  }

  test('adds and removes, consistently for every listener', () async {
    await signIn();
    expect(cubit.state.status, FavoritesStatus.ready);

    cubit.add(product('a'));
    expect(cubit.state.contains('a'), isTrue); // optimistic
    await settle();
    expect(repo.of('alice').map((p) => p.id), ['a']);
    expect(analytics.events, ['add_to_wishlist:a']);

    expect(cubit.remove('a'), isNotNull);
    await settle();
    expect(cubit.state.favorites, isEmpty);
    expect(repo.of('alice'), isEmpty);
    expect(cubit.remove('a'), isNull);
  });

  test('undo restores a removed favorite', () async {
    await signIn();
    cubit.add(product('a'));
    await settle();
    cubit.remove('a')!();
    await settle();
    expect(cubit.state.contains('a'), isTrue);
    expect(repo.of('alice').map((p) => p.id), ['a']);
  });

  test('an undo from before signing out touches nobody else', () async {
    await signIn();
    cubit.add(product('a'));
    await settle();
    final undo = cubit.remove('a')!;
    auth.emitUser(null);
    await settle();
    undo();
    expect(cubit.state.favorites, isEmpty);
    expect(phone.favorites, isEmpty);
    auth.emitUser(bob);
    await settle();
    await settle();
    undo();
    await settle();
    expect(repo.of('bob'), isEmpty);
  });

  test('failed writes roll back and are reported once each', () async {
    await signIn();
    repo.failWrites = const NetworkFailure();
    cubit.add(product('a'));
    await settle();
    await settle();
    expect(cubit.state.contains('a'), isFalse);
    expect(cubit.state.syncFailureCount, 1);
  });

  test('does nothing before the session is known', () {
    cubit.add(product('a'));
    expect(cubit.state.status, FavoritesStatus.loading);
    expect(cubit.state.favorites, isEmpty);
  });

  test('without an account they stay on the phone, newest first', () async {
    auth.emitUser(null);
    await settle();
    cubit
      ..add(product('a'))
      ..add(product('b'));
    expect(phone.favorites.map((p) => p.id), ['b', 'a']);
    cubit.remove('b');
    expect(phone.favorites.map((p) => p.id), ['a']);
    expect(repo.of('alice'), isEmpty);
  });

  test('signing in moves them into the account once', () async {
    auth.emitUser(null);
    await settle();
    cubit.add(product('a'));
    repo.failWrites = const NetworkFailure();
    await signIn();
    expect(phone.waiting['alice'], hasLength(1)); // not lost while offline
    expect(cubit.state.waitingCount, 1);
    expect(cubit.state.syncFailureCount, 0);

    repo.failWrites = null;
    await cubit.moveGuestFavorites();
    await settle();
    expect(phone.waiting['alice'], isEmpty);
    expect(cubit.state.waitingCount, 0);
    expect(cubit.state.favorites.map((p) => p.id), ['a']);
  });

  test('a move that waits is for the account it was started for', () async {
    auth.emitUser(null);
    await settle();
    cubit.add(product('milk'));
    repo.failWrites = const NetworkFailure();
    await signIn();
    repo.failWrites = null;

    auth.emitUser(null);
    await settle();
    expect(cubit.state.favorites, isEmpty);
    auth.emitUser(bob);
    await settle();
    await settle();
    expect(repo.of('bob'), isEmpty);

    auth.emitUser(null);
    await settle();
    await signIn();
    await settle();
    expect(repo.of('alice').single.id, 'milk');
  });

  test('a broken stream stays a failure when a heart is tapped', () async {
    await signIn();
    cubit.add(product('a'));
    await settle();
    repo.failStream('alice', const PermissionFailure());
    await settle();
    cubit.remove('a')!();
    expect(cubit.state.status, FavoritesStatus.failure);
    expect(cubit.state.failure, const PermissionFailure());
  });
}
