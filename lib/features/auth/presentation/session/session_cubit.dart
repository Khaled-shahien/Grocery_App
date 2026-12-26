import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:grocery_app/core/error/result.dart';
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
  }) : _auth = authRepository,
       _profiles = profileRepository,
       _crashReporter = crashReporter,
       super(const SessionState.unknown()) {
    _userSubscription = _auth.userChanges().listen(
      _onUserChanged,
      onError: _onUserStreamError,
    );
  }

  final AuthRepository _auth;
  final ProfileRepository _profiles;
  final CrashReporter _crashReporter;
  late final StreamSubscription<AppUser?> _userSubscription;
  StreamSubscription<UserProfile?>? _profileSubscription;

  /// Without an answer about the account the app would wait on the splash
  /// screen for ever, so it goes on without one.
  void _onUserStreamError(Object error, StackTrace stackTrace) {
    unawaited(
      _crashReporter.recordError(error, stackTrace, reason: 'user stream'),
    );
    if (state.status == SessionStatus.unknown) {
      emit(const SessionState.unauthenticated());
    }
  }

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
      if (!sameUser) {
        _profileRetries = 0;
        _watchProfile(user.uid);
      }
    }
  }

  void _watchProfile(String uid) {
    unawaited(_profileSubscription?.cancel());
    _profileSubscription = _profiles
        .watchProfile(uid)
        .listen(
          (profile) {
            _profileRetries = 0;
            final user = state.user;
            if (user != null && user.uid == uid) {
              emit(SessionState.authenticated(user, profile: profile));
            }
          },
          // Firestore ends a snapshot stream after an error (e.g. a brief
          // permission error while auth propagates). Retry with backoff while
          // the same user is still signed in; meanwhile the UI falls back to
          // the email.
          onError: (Object _) {
            final delay = Duration(seconds: 2 << _profileRetries.clamp(0, 4));
            _profileRetries++;
            _profileRetryTimer?.cancel();
            _profileRetryTimer = Timer(delay, () {
              if (!isClosed && state.uid == uid) _watchProfile(uid);
            });
          },
          onDone: () {},
        );
  }

  int _profileRetries = 0;
  Timer? _profileRetryTimer;

  Future<Result<void>> signOut() => _auth.signOut();

  /// Refreshes `emailVerified` after the user taps the link in the email.
  Future<Result<AppUser>> refreshUser() async {
    final result = await _auth.reloadUser();
    // Skip if the cubit closed or the user signed out / switched meanwhile.
    if (result case Success(
      :final value,
    ) when !isClosed && state.uid == value.uid) {
      emit(SessionState.authenticated(value, profile: state.profile));
    }
    return result;
  }

  @override
  Future<void> close() async {
    _profileRetryTimer?.cancel();
    await _userSubscription.cancel();
    await _profileSubscription?.cancel();
    return super.close();
  }
}
