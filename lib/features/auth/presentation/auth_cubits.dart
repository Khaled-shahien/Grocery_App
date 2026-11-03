import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:grocery_app/core/error/result.dart';
import 'package:grocery_app/core/observability/analytics.dart';
import 'package:grocery_app/core/presentation/submission_state.dart';
import 'package:grocery_app/features/auth/domain/repositories/auth_repository.dart';

/// Sign-in form. Navigation on success is handled by the router reacting to
/// the session, so this cubit only reports the outcome.
class SignInCubit extends Cubit<SubmissionState> {
  SignInCubit(this._auth, this._analytics)
    : super(const SubmissionState.idle());

  final AuthRepository _auth;
  final AnalyticsService _analytics;

  Future<void> submit({required String email, required String password}) async {
    if (state.isSubmitting) return; // double-tap guard
    emit(const SubmissionState.submitting());
    final result = await _auth.signIn(email: email, password: password);
    if (isClosed) return;
    switch (result) {
      case Success():
        unawaited(_analytics.logLogin());
        emit(const SubmissionState.success());
      case Err(:final failure):
        emit(SubmissionState.failure(failure));
    }
  }
}

class SignUpCubit extends Cubit<SubmissionState> {
  SignUpCubit(this._auth, this._analytics)
    : super(const SubmissionState.idle());

  final AuthRepository _auth;
  final AnalyticsService _analytics;

  Future<void> submit({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
  }) async {
    if (state.isSubmitting) return;
    emit(const SubmissionState.submitting());
    final result = await _auth.signUp(
      firstName: firstName,
      lastName: lastName,
      email: email,
      password: password,
    );
    if (isClosed) return;
    switch (result) {
      case Success():
        unawaited(_analytics.logSignUp());
        emit(const SubmissionState.success());
      case Err(:final failure):
        emit(SubmissionState.failure(failure));
    }
  }
}

class ForgotPasswordCubit extends Cubit<SubmissionState> {
  ForgotPasswordCubit(this._auth) : super(const SubmissionState.idle());

  final AuthRepository _auth;

  Future<void> submit(String email) async {
    if (state.isSubmitting) return;
    emit(const SubmissionState.submitting());
    final result = await _auth.sendPasswordResetEmail(email);
    if (isClosed) return;
    emit(switch (result) {
      Success() => const SubmissionState.success(),
      Err(:final failure) => SubmissionState.failure(failure),
    });
  }
}
