import 'package:grocery_app/core/error/result.dart';
import 'package:grocery_app/features/auth/domain/entities/user_entity.dart';

abstract class AuthRepo {
  Future<Result<UserEntity>> createAccountWithEmailPassword({
    required String fName,
    required String lName,
    required String email,
    required String password,
  });

  Future<Result<UserEntity>> signInWithEmailPassword({
    required String email,
    required String password,
  });

  Future saveUserData({required UserEntity user});
  Future deleteUserData();
}
