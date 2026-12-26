import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:grocery_app/app/router/app_routes.dart';
import 'package:grocery_app/core/l10n/l10n.dart';
import 'package:grocery_app/core/presentation/submission_state.dart';
import 'package:grocery_app/core/theme/app_tokens.dart';
import 'package:grocery_app/core/utils/validators.dart';
import 'package:grocery_app/core/widgets/form_fields.dart';
import 'package:grocery_app/core/widgets/snack_bars.dart';
import 'package:grocery_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:grocery_app/features/auth/presentation/auth_cubits.dart';
import 'package:grocery_app/features/auth/presentation/widgets/auth_scaffold.dart';

/// Sends a password-reset email (previously a dead button, audit M-07).
class ForgotPasswordScreen extends StatelessWidget {
  const ForgotPasswordScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => ForgotPasswordCubit(context.read<AuthRepository>()),
      child: const _ForgotPasswordView(),
    );
  }
}

class _ForgotPasswordView extends StatefulWidget {
  const _ForgotPasswordView();

  @override
  State<_ForgotPasswordView> createState() => _ForgotPasswordViewState();
}

class _ForgotPasswordViewState extends State<_ForgotPasswordView> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _submit() {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    unawaited(context.read<ForgotPasswordCubit>().submit(_email.text));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;
    return BlocConsumer<ForgotPasswordCubit, SubmissionState>(
      listenWhen: (previous, current) => current.failure != previous.failure,
      listener: (context, state) {
        if (state.failure case final failure?) {
          showSnackBar(context, failure.message(l10n));
        }
      },
      builder: (context, state) {
        final sent = state.status == SubmissionStatus.success;
        return AuthScaffold(
          title: l10n.forgotPasswordTitle,
          subtitle: sent ? null : l10n.forgotPasswordBody,
          showBackButton: true,
          child: sent
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        l10n.resetLinkSent(_email.text.trim()),
                        style: context.textTheme.bodyLarge,
                      ),
                    ),
                    SizedBox(height: spacing.xl),
                    FilledButton(
                      onPressed: () => Navigator.of(context).canPop()
                          ? Navigator.of(context).pop()
                          : context.go(AppRoutes.login),
                      child: Text(l10n.backToSignIn),
                    ),
                  ],
                )
              : Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppTextField(
                        controller: _email,
                        label: l10n.emailLabel,
                        enabled: !state.isSubmitting,
                        prefixIcon: Icons.alternate_email_rounded,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.send,
                        autofillHints: const [AutofillHints.email],
                        validator: (value) => Validators.email(value, l10n),
                        onFieldSubmitted: (_) => _submit(),
                      ),
                      SizedBox(height: spacing.xl),
                      LoadingButton(
                        label: l10n.sendResetLink,
                        loading: state.isSubmitting,
                        onPressed: _submit,
                      ),
                    ],
                  ),
                ),
        );
      },
    );
  }
}
