import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:grocery_app/core/error/failure.dart';
import 'package:grocery_app/core/error/failure_mapper.dart';
import 'package:grocery_app/core/error/result.dart';
import 'package:grocery_app/core/firebase/firestore_paths.dart';
import 'package:grocery_app/core/observability/crash_reporter.dart';
import 'package:grocery_app/features/auth/data/dtos/user_profile_dto.dart';
import 'package:grocery_app/features/auth/data/repositories/user_data_purger.dart';
import 'package:grocery_app/features/auth/domain/entities/app_user.dart';
import 'package:grocery_app/features/auth/domain/repositories/auth_repository.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({
    required FirebaseAuth auth,
    required FirebaseFirestore firestore,
    required UserDataPurger purger,
    required FailureMapper failureMapper,
    required CrashReporter crashReporter,
  }) : _auth = auth,
       _firestore = firestore,
       _purger = purger,
       _failureMapper = failureMapper,
       _crashReporter = crashReporter;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final UserDataPurger _purger;
  final FailureMapper _failureMapper;
  final CrashReporter _crashReporter;

  /// How long sign-up waits for the profile write before moving on.
  static const profileWriteTimeout = Duration(seconds: 8);

  static AppUser? _toAppUser(User? user) => user == null
      ? null
      : AppUser(
          uid: user.uid,
          email: user.email ?? '',
          emailVerified: user.emailVerified,
        );

  @override
  Stream<AppUser?> userChanges() => _auth.userChanges().map(_toAppUser);

  @override
  AppUser? get currentUser => _toAppUser(_auth.currentUser);

  @override
  Future<Result<AppUser>> signIn({
    required String email,
    required String password,
  }) {
    // The profile document is loaded separately by the session; a missing
    // profile must not turn a successful sign-in into an error (H-01).
    return _failureMapper.guard(() async {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return _requireUser(credential.user);
    });
  }

  @override
  Future<Result<AppUser>> signUp({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
  }) {
    return _failureMapper.guard(() async {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = _requireUser(credential.user);

      try {
        // Offline, Firestore queues the write and this future only completes
        // once the server acknowledges it. Wait briefly, then continue: the
        // queued write still syncs when the device is back online.
        await _firestore
            .userDoc(user.uid)
            .set(
              UserProfileDto.forCreate(
                UserProfile(
                  uid: user.uid,
                  firstName: firstName.trim(),
                  lastName: lastName.trim(),
                  email: user.email,
                ),
              ),
            )
            .timeout(profileWriteTimeout);
      } on TimeoutException {
        // Expected offline; not an error.
      } on Object catch (error, stackTrace) {
        // The account exists and the user is signed in; the UI falls back
        // to the email until a profile exists. Report, but don't fail.
        unawaited(
          _crashReporter.recordError(
            error,
            stackTrace,
            reason: 'profile create after sign-up',
          ),
        );
      }

      unawaited(
        credential.user!.sendEmailVerification().catchError((Object e) {}),
      );
      return user;
    });
  }

  @override
  Future<Result<void>> sendPasswordResetEmail(String email) async {
    final result = await _failureMapper.guard(
      () => _auth.sendPasswordResetEmail(email: email.trim()),
    );
    // Don't reveal whether an account exists for this address: Firebase
    // reports `user-not-found` (mapped to invalidCredentials) when email
    // enumeration protection is off.
    if (result case Err(
      failure: AuthFailure(code: AuthFailureCode.invalidCredentials),
    )) {
      return const Success(null);
    }
    return result;
  }

  @override
  Future<Result<void>> sendEmailVerification() {
    return _failureMapper.guard(() async {
      final user = _auth.currentUser;
      if (user == null) {
        throw const AuthFailure(AuthFailureCode.sessionExpired);
      }
      await user.sendEmailVerification();
    });
  }

  @override
  Future<Result<AppUser>> reloadUser() {
    return _failureMapper.guard(() async {
      final user = _auth.currentUser;
      if (user == null) {
        throw const AuthFailure(AuthFailureCode.sessionExpired);
      }
      await user.reload();
      return _requireUser(_auth.currentUser);
    });
  }

  @override
  Future<Result<void>> signOut() => _failureMapper.guard(_auth.signOut);

  @override
  Future<Result<void>> deleteAccount({required String password}) {
    return _failureMapper.guard(() async {
      final user = _auth.currentUser;
      final email = user?.email;
      if (user == null || email == null) {
        throw const AuthFailure(AuthFailureCode.sessionExpired);
      }
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: email, password: password),
      );
      // Data first: if this fails the account still exists and the user can
      // retry, instead of leaving orphaned data behind.
      await _purger.purge(user.uid);
      await user.delete();
    }, reason: 'account deletion');
  }

  AppUser _requireUser(User? user) {
    final appUser = _toAppUser(user);
    if (appUser == null) throw const AuthFailure(AuthFailureCode.unknown);
    return appUser;
  }
}

class FirestoreProfileRepository implements ProfileRepository {
  FirestoreProfileRepository({
    required FirebaseFirestore firestore,
    required FailureMapper failureMapper,
  }) : _firestore = firestore,
       _failureMapper = failureMapper;

  final FirebaseFirestore _firestore;
  final FailureMapper _failureMapper;

  @override
  Stream<UserProfile?> watchProfile(String uid) => _failureMapper.mapErrors(
    _firestore
        .userDoc(uid)
        .snapshots()
        .map((snapshot) => UserProfileDto.fromJson(uid, snapshot.data())),
    reason: 'profile stream',
  );

  @override
  Future<Result<void>> updateName({
    required String uid,
    required String firstName,
    required String lastName,
  }) {
    return _failureMapper.guard(() async {
      final write = _firestore
          .userDoc(uid)
          .update(
            UserProfileDto.forNameUpdate(
              firstName: firstName.trim(),
              lastName: lastName.trim(),
            ),
          );
      // Offline the update is queued (and already visible through the
      // profile stream); don't keep the UI busy until it syncs.
      try {
        await write.timeout(FirebaseAuthRepository.profileWriteTimeout);
      } on TimeoutException {
        unawaited(write.catchError((Object _) {}));
      }
    });
  }
}
