import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:grocery_app/core/error/failure.dart';
import 'package:grocery_app/core/error/result.dart';
import 'package:grocery_app/core/presentation/submission_state.dart';
import 'package:grocery_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:grocery_app/features/auth/presentation/session/session_cubit.dart';

enum AccountAction {
  resendVerification,
  refreshVerification,
  updateName,
  signOut,
  deleteAccount,
}

class AccountState extends Equatable {
  const AccountState({
    this.action,
    this.submission = const SubmissionState.idle(),
  });

  /// The action [submission] refers to.
  final AccountAction? action;
  final SubmissionState submission;

  bool isBusy(AccountAction action) =>
      this.action == action && submission.isSubmitting;

  @override
  List<Object?> get props => [action, submission];
}

/// Account actions on the profile screen. One action runs at a time.
class AccountCubit extends Cubit<AccountState> {
  AccountCubit({
    required AuthRepository authRepository,
    required ProfileRepository profileRepository,
    required SessionCubit session,
  }) : _auth = authRepository,
       _profiles = profileRepository,
       _session = session,
       super(const AccountState());

  final AuthRepository _auth;
  final ProfileRepository _profiles;
  final SessionCubit _session;

  Future<void> resendVerification() =>
      _run(AccountAction.resendVerification, _auth.sendEmailVerification);

  Future<void> refreshVerification() =>
      _run(AccountAction.refreshVerification, _session.refreshUser);

  Future<void> updateName({
    required String firstName,
    required String lastName,
  }) {
    final uid = _session.state.uid;
    if (uid == null) {
      return _fail(
        AccountAction.updateName,
        const AuthFailure(AuthFailureCode.sessionExpired),
      );
    }
    return _run(
      AccountAction.updateName,
      () => _profiles.updateName(
        uid: uid,
        firstName: firstName,
        lastName: lastName,
      ),
    );
  }

  Future<void> signOut() => _run(AccountAction.signOut, _session.signOut);

  Future<void> deleteAccount(String password) => _run(
    AccountAction.deleteAccount,
    () => _auth.deleteAccount(password: password),
  );

  Future<void> _run<T>(
    AccountAction action,
    Future<Result<T>> Function() body,
  ) async {
    if (state.submission.isSubmitting) return;
    emit(
      AccountState(
        action: action,
        submission: const SubmissionState.submitting(),
      ),
    );
    final result = await body();
    if (isClosed) return;
    emit(
      AccountState(
        action: action,
        submission: switch (result) {
          Success() => const SubmissionState.success(),
          Err(:final failure) => SubmissionState.failure(failure),
        },
      ),
    );
  }

  Future<void> _fail(AccountAction action, Failure failure) async {
    emit(
      AccountState(
        action: action,
        submission: SubmissionState.failure(failure),
      ),
    );
  }
}
