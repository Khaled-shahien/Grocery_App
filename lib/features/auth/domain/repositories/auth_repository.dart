import 'package:grocery_app/core/error/result.dart';
import 'package:grocery_app/features/auth/domain/entities/app_user.dart';

abstract interface class AuthRepository {
  /// Emits on sign-in, sign-out, token revocation and profile changes such
  /// as email verification. `null` means signed out.
  Stream<AppUser?> userChanges();

  AppUser? get currentUser;

  Future<Result<AppUser>> signIn({
    required String email,
    required String password,
  });

  /// Creates the account and its profile document, then sends a
  /// verification email (best effort).
  Future<Result<AppUser>> signUp({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
  });

  /// Always succeeds for unknown emails as well, to avoid account
  /// enumeration.
  Future<Result<void>> sendPasswordResetEmail(String email);

  Future<Result<void>> sendEmailVerification();

  /// Refreshes `emailVerified` from the server.
  Future<Result<AppUser>> reloadUser();

  Future<Result<void>> signOut();

  /// Re-authenticates with [password], deletes all of the user's data and
  /// then the account itself.
  Future<Result<void>> deleteAccount({required String password});
}

abstract interface class ProfileRepository {
  /// `null` when the profile document does not exist (e.g. legacy accounts).
  Stream<UserProfile?> watchProfile(String uid);

  Future<Result<void>> updateName({
    required String uid,
    required String firstName,
    required String lastName,
  });
}
