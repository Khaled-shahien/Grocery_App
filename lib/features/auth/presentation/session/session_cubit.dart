import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:grocery_app/core/error/result.dart';
import 'package:grocery_app/core/observability/analytics.dart';
import 'package:grocery_app/core/observability/crash_reporter.dart';
import 'package:grocery_app/features/auth/domain/entities/app_user.dart';
import 'package:grocery_app/features/auth/domain/repositories/auth_repository.dart';

enum SessionStatus { unknown, unauthenticated, authenticated }

class SessionState extends Equatable {
  const SessionState._({required this.status, this.user, this.profile});

  const SessionState.unknown() : this._(status: SessionStatus.unknown);

  const SessionState.unauthenticated()
    : this._(status: SessionStatus.unauthenticated);

  const SessionState.authenticated(AppUser user, {UserProfile? profile})
    : this._(status: SessionStatus.authenticated, user: user, profile: profile);

  final SessionStatus status;
  final AppUser? user;

  /// Null while loading or for accounts without a profile document.
  final UserProfile? profile;

  bool get isAuthenticated => status == SessionStatus.authenticated;

  String? get uid => user?.uid;

  /// First name when known, otherwise the part of the email before "@".
  String get displayName {
    final first = profile?.firstName ?? '';
    if (first.isNotEmpty) return first;
    final email = user?.email ?? '';
    return email.contains('@') ? email.split('@').first : email;
  }

  @override
  List<Object?> get props => [status, user, profile];
}

/// Single source of truth for "who is signed in".
///
/// Drives routing (go_router redirect), and every per-user cubit (cart,
/// favorites) listens to it so all user state resets on sign-out (H-04).
class SessionCubit extends Cubit<SessionState> {
  SessionCubit({
    required AuthRepository authRepository,
    required ProfileRepository profileRepository,
    required CrashReporter crashReporter,
    required AnalyticsService analytics,
  }) : _auth = authRepository,
       _profiles = profileRepository,
       _crashReporter = crashReporter,
       _analytics = analytics,
       super(const SessionState.unknown()) {
    _userSubscription = _auth.userChanges().listen(_onUserChanged);
  }

  final AuthRepository _auth;
  final ProfileRepository _profiles;
  final CrashReporter _crashReporter;
  final AnalyticsService _analytics;
  late final StreamSubscription<AppUser?> _userSubscription;
  StreamSubscription<UserProfile?>? _profileSubscription;

  void _onUserChanged(AppUser? user) {
    final previousUid = state.uid;
    if (user == null) {
      unawaited(_profileSubscription?.cancel());
      _profileSubscription = null;
      emit(const SessionState.unauthenticated());
    } else {
      final sameUser = user.uid == previousUid;
      emit(
        SessionState.authenticated(
          user,
          profile: sameUser ? state.profile : null,
        ),
      );
      if (!sameUser) _watchProfile(user.uid);
    }
    if (user?.uid != previousUid) {
      unawaited(_crashReporter.setUserId(user?.uid));
      unawaited(_analytics.setUserId(user?.uid));
    }
  }

  void _watchProfile(String uid) {
    unawaited(_profileSubscription?.cancel());
    _profileSubscription = _profiles.watchProfile(uid).listen(
      (profile) {
        final user = state.user;
        if (user != null && user.uid == uid) {
          emit(SessionState.authenticated(user, profile: profile));
        }
      },
      // Permission errors happen briefly during sign-out; the profile
      // simply stays empty and the UI falls back to the email.
      onError: (Object _) {},
    );
  }

  Future<Result<void>> signOut() => _auth.signOut();

  /// Refreshes `emailVerified` after the user taps the link in the email.
  Future<Result<AppUser>> refreshUser() async {
    final result = await _auth.reloadUser();
    if (result case Success(:final value)) {
      emit(SessionState.authenticated(value, profile: state.profile));
    }
    return result;
  }

  @override
  Future<void> close() async {
    await _userSubscription.cancel();
    await _profileSubscription?.cancel();
    return super.close();
  }
}
