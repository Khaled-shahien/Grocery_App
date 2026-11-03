import 'package:equatable/equatable.dart';
import 'package:grocery_app/core/error/failure.dart';

enum SubmissionStatus { idle, submitting, success, failure }

/// State of a one-shot action such as submitting a form.
class SubmissionState extends Equatable {
  const SubmissionState._(this.status, [this.failure]);

  const SubmissionState.idle() : this._(SubmissionStatus.idle);

  const SubmissionState.submitting() : this._(SubmissionStatus.submitting);

  const SubmissionState.success() : this._(SubmissionStatus.success);

  const SubmissionState.failure(Failure failure)
    : this._(SubmissionStatus.failure, failure);

  final SubmissionStatus status;
  final Failure? failure;

  bool get isSubmitting => status == SubmissionStatus.submitting;

  @override
  List<Object?> get props => [status, failure];
}
