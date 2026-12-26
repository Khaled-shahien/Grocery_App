import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grocery_app/core/error/failure.dart';
import 'package:grocery_app/core/presentation/submission_state.dart';
import 'package:grocery_app/features/auth/domain/entities/app_user.dart';
import 'package:grocery_app/features/auth/presentation/auth_cubits.dart';
import 'package:grocery_app/features/auth/presentation/session/session_cubit.dart';

import '../../helpers/fake_repositories.dart';
import '../../helpers/fakes.dart';

void main() {
  late FakeAuthRepository auth;
  late FakeProfileRepository profiles;
  late RecordingCrashReporter crash;
  late RecordingAnalytics analytics;

  setUp(() {
    auth = FakeAuthRepository();
    profiles = FakeProfileRepository();
    crash = RecordingCrashReporter();
    analytics = RecordingAnalytics();
  });

  tearDown(() => auth.dispose());

  SessionCubit buildSession() => SessionCubit(
    authRepository: auth,
    profileRepository: profiles,
    crashReporter: crash,
  );

  group('SessionCubit', () {
    test('starts unknown (splash) until auth state arrives', () {
      expect(buildSession().state.status, SessionStatus.unknown);
    });

    blocTest<SessionCubit, SessionState>(
      'follows sign-in, profile load and sign-out',
      build: buildSession,
      act: (cubit) async {
        auth.emitUser(alice);
        await Future<void>.delayed(Duration.zero);
        profiles
            .controllerFor(alice.uid)
            .add(
              const UserProfile(
                uid: 'alice',
                firstName: 'Alice',
                lastName: 'Smith',
                email: 'alice@example.com',
              ),
            );
        await Future<void>.delayed(Duration.zero);
        auth.emitUser(null);
      },
      expect: () => [
        const SessionState.authenticated(alice),
        isA<SessionState>()
            .having((s) => s.displayName, 'displayName', 'Alice')
            .having((s) => s.profile?.fullName, 'fullName', 'Alice Smith'),
        const SessionState.unauthenticated(),
      ],
    );

    test(
      'a broken account stream does not leave the app on the splash',
      () async {
        final cubit = buildSession();
        auth.emitError(StateError('storage'));
        await Future<void>.delayed(Duration.zero);
        expect(cubit.state.status, SessionStatus.unauthenticated);
        expect(crash.errors, hasLength(1));
        await cubit.close();
      },
    );

    test('a later stream error does not sign anybody out', () async {
      final cubit = buildSession();
      auth.emitUser(alice);
      await Future<void>.delayed(Duration.zero);
      auth.emitError(StateError('storage'));
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.uid, 'alice');
      await cubit.close();
    });

    test('falls back to the email prefix when there is no profile', () {
      expect(const SessionState.authenticated(alice).displayName, 'alice');
    });

    blocTest<SessionCubit, SessionState>(
      'switching accounts drops the previous profile',
      build: buildSession,
      act: (cubit) async {
        auth.emitUser(alice);
        await Future<void>.delayed(Duration.zero);
        profiles
            .controllerFor('alice')
            .add(
              const UserProfile(
                uid: 'alice',
                firstName: 'A',
                lastName: 'S',
                email: '',
              ),
            );
        await Future<void>.delayed(Duration.zero);
        auth.emitUser(bob);
      },
      skip: 2,
      expect: () => [const SessionState.authenticated(bob)],
    );

    blocTest<SessionCubit, SessionState>(
      'refreshUser picks up email verification',
      build: buildSession,
      act: (cubit) async {
        auth.emitUser(alice);
        await Future<void>.delayed(Duration.zero);
        await cubit.refreshUser();
      },
      expect: () => [
        const SessionState.authenticated(alice),
        isA<SessionState>().having(
          (s) => s.user?.emailVerified,
          'emailVerified',
          isTrue,
        ),
      ],
    );
  });

  group('SignInCubit', () {
    blocTest<SignInCubit, SubmissionState>(
      'success logs a login event',
      build: () => SignInCubit(auth, analytics),
      act: (cubit) => cubit.submit(email: 'a@b.co', password: 'secret'),
      expect: () => const [
        SubmissionState.submitting(),
        SubmissionState.success(),
      ],
      verify: (_) => expect(analytics.events, ['login']),
    );

    blocTest<SignInCubit, SubmissionState>(
      'failure carries a typed failure',
      setUp: () => auth.nextFailure = const AuthFailure(
        AuthFailureCode.invalidCredentials,
      ),
      build: () => SignInCubit(auth, analytics),
      act: (cubit) => cubit.submit(email: 'a@b.co', password: 'bad'),
      expect: () => const [
        SubmissionState.submitting(),
        SubmissionState.failure(
          AuthFailure(AuthFailureCode.invalidCredentials),
        ),
      ],
    );

    test('ignores double submission while in flight', () async {
      final cubit = SignInCubit(auth, analytics);
      await Future.wait([
        cubit.submit(email: 'a@b.co', password: 'x'),
        cubit.submit(email: 'a@b.co', password: 'x'),
      ]);
      expect(auth.signInCalls, 1);
    });
  });

  group('SignUpCubit', () {
    blocTest<SignUpCubit, SubmissionState>(
      'success logs sign_up',
      build: () => SignUpCubit(auth, analytics),
      act: (cubit) => cubit.submit(
        firstName: 'A',
        lastName: 'B',
        email: 'a@b.co',
        password: 'abcd1234',
      ),
      expect: () => const [
        SubmissionState.submitting(),
        SubmissionState.success(),
      ],
      verify: (_) => expect(analytics.events, ['sign_up']),
    );

    blocTest<SignUpCubit, SubmissionState>(
      'email already in use',
      setUp: () => auth.nextFailure = const AuthFailure(
        AuthFailureCode.emailAlreadyInUse,
      ),
      build: () => SignUpCubit(auth, analytics),
      act: (cubit) => cubit.submit(
        firstName: 'A',
        lastName: 'B',
        email: 'a@b.co',
        password: 'abcd1234',
      ),
      expect: () => const [
        SubmissionState.submitting(),
        SubmissionState.failure(AuthFailure(AuthFailureCode.emailAlreadyInUse)),
      ],
    );
  });

  group('ForgotPasswordCubit', () {
    blocTest<ForgotPasswordCubit, SubmissionState>(
      'reports success',
      build: () => ForgotPasswordCubit(auth),
      act: (cubit) => cubit.submit('a@b.co'),
      expect: () => const [
        SubmissionState.submitting(),
        SubmissionState.success(),
      ],
    );

    blocTest<ForgotPasswordCubit, SubmissionState>(
      'reports network failures',
      setUp: () => auth.nextFailure = const NetworkFailure(),
      build: () => ForgotPasswordCubit(auth),
      act: (cubit) => cubit.submit('a@b.co'),
      expect: () => const [
        SubmissionState.submitting(),
        SubmissionState.failure(NetworkFailure()),
      ],
    );
  });
}
