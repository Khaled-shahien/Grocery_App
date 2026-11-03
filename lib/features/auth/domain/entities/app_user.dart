import 'package:equatable/equatable.dart';

/// The authenticated account (identity only).
class AppUser extends Equatable {
  const AppUser({
    required this.uid,
    required this.email,
    required this.emailVerified,
  });

  final String uid;
  final String email;
  final bool emailVerified;

  @override
  List<Object?> get props => [uid, email, emailVerified];
}

/// The user's profile document (`users/{uid}`).
class UserProfile extends Equatable {
  const UserProfile({
    required this.uid,
    required this.firstName,
    required this.lastName,
    required this.email,
  });

  final String uid;
  final String firstName;
  final String lastName;
  final String email;

  String get fullName => '$firstName $lastName'.trim();

  @override
  List<Object?> get props => [uid, firstName, lastName, email];
}
