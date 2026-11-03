import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:grocery_app/features/auth/domain/entities/app_user.dart';
import 'package:grocery_app/features/catalog/data/dtos/json_readers.dart';

/// `users/{uid}` document. Field names are kept from v1.0.0 (`uId`,
/// `fName`, `lName`) so existing documents stay valid (D-09).
abstract final class UserProfileDto {
  static UserProfile? fromJson(String uid, Map<String, Object?>? json) {
    if (json == null) return null;
    return UserProfile(
      uid: uid,
      firstName: JsonReaders.string(json['fName']) ?? '',
      lastName: JsonReaders.string(json['lName']) ?? '',
      email: JsonReaders.string(json['email']) ?? '',
    );
  }

  static Map<String, Object?> forCreate(UserProfile profile) => {
    'uId': profile.uid,
    'fName': profile.firstName,
    'lName': profile.lastName,
    'email': profile.email,
    'createdAt': FieldValue.serverTimestamp(),
  };

  static Map<String, Object?> forNameUpdate({
    required String firstName,
    required String lastName,
  }) => {
    'fName': firstName,
    'lName': lastName,
    'updatedAt': FieldValue.serverTimestamp(),
  };
}
