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
  late SessionCubit session;
  late RecordingAnalytics analytics;
  late FavoritesCubit cubit;

  setUp(() {
    auth = FakeAuthRepository();
    repo = FakeFavoritesRepository();
    analytics = RecordingAnalytics();
    session = SessionCubit(
      authRepository: auth,
      profileRepository: FakeProfileRepository(),
      crashReporter: RecordingCrashReporter(),
      analytics: analytics,
    );
    cubit = FavoritesCubit(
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

  Future<void> signIn() async {
    auth.emitUser(alice);
    await settle();
    await settle();
  }

  test('toggle adds then removes, consistently for every listener', () async {
    await signIn();
    expect(cubit.state.status, FavoritesStatus.ready);

    expect(cubit.toggle(product('a')), isTrue);
    expect(cubit.state.contains('a'), isTrue); // optimistic
    await settle();
    expect(repo.of('alice').map((p) => p.id), ['a']);
    expect(analytics.events, ['add_to_wishlist:a']);

    expect(cubit.toggle(product('a')), isFalse);
    await settle();
    expect(cubit.state.ids, isEmpty);
    expect(repo.of('alice'), isEmpty);
  });

  test('undo restores a removed favorite', () async {
    await signIn();
    cubit.toggle(product('a'));
    await settle();
    final removed = cubit.remove('a')!;
    cubit.restore(removed);
    await settle();
    expect(cubit.state.contains('a'), isTrue);
  });

  test('failed writes roll back and are reported once each', () async {
    await signIn();
    repo.failWrites = const NetworkFailure();
    cubit.toggle(product('a'));
    await settle();
    await settle();
    expect(cubit.state.contains('a'), isFalse);
    expect(cubit.state.syncFailureCount, 1);
  });

  test('does nothing while signed out and resets on sign-out', () async {
    expect(cubit.toggle(product('a')), isNull);
    await signIn();
    cubit.toggle(product('a'));
    await settle();
    auth.emitUser(null);
    await settle();
    expect(cubit.state.status, FavoritesStatus.signedOut);
    expect(cubit.state.favorites, isEmpty);
  });
}
