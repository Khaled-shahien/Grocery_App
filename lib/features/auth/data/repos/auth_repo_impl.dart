import 'dart:convert';

import 'package:grocery_app/core/errors/custom_exception.dart';
import 'package:grocery_app/core/error/failure.dart';
import 'package:grocery_app/core/error/result.dart';
import 'package:grocery_app/core/services/firebase_auth_service.dart';
import 'package:grocery_app/core/services/firebase_store_service.dart';
import 'package:grocery_app/core/services/shared_preferences_singleton.dart';
import 'package:grocery_app/features/auth/data/models/user_model.dart';
import 'package:grocery_app/features/auth/domain/entities/user_entity.dart';
import 'package:grocery_app/features/auth/domain/repos/auth_repo.dart';

import '../../../../core/constants/constants.dart';

class AuthRepoImpl extends AuthRepo {
  final FirebaseAuthService firebaseAuthService = FirebaseAuthService();
  final FirebaseStoreService firebaseStoreService = FirebaseStoreService();

  @override
  Future<Result<UserEntity>> createAccountWithEmailPassword({
    required String fName,
    required String lName,
    required String email,
    required String password,
  }) async {
    try {
      final user = await firebaseAuthService.createAccountWithEmail(
        email: email,
        password: password,
      );
      UserEntity userEntity = UserEntity(
        uId: user.uid,
        fName: fName,
        lName: lName,
        email: email,
      );
      await firebaseStoreService.addUserData(
        data: UserModel.fromEntity(userEntity).toJson(),
        docId: userEntity.uId,
      );
      return Success(userEntity);
    } on CustomExceptions {
      return const Err(AuthFailure(AuthFailureCode.unknown));
    } catch (e) {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<Result<UserEntity>> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    try {
      final user = await firebaseAuthService.signInWithEmailPassword(
        email: email,
        password: password,
      );
      UserModel userModel = await firebaseStoreService.getUserData(
        docId: user.uid,
      );
      await saveUserData(user: userModel.toEntity());
      return Success(userModel.toEntity());
    } on CustomExceptions {
      return const Err(AuthFailure(AuthFailureCode.unknown));
    } catch (e) {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future saveUserData({required UserEntity user}) async {
    var jsonData = jsonEncode(UserModel.fromEntity(user).toJson());
    await AppPrefs.setString(kUserData, jsonData);
  }

  @override
  Future deleteUserData() async {
    await AppPrefs.delete(kUserData);
  }
}
