import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:grocery_app/app/router/app_routes.dart';
import 'package:grocery_app/core/l10n/l10n.dart';
import 'package:grocery_app/core/observability/analytics.dart';
import 'package:grocery_app/core/presentation/submission_state.dart';
import 'package:grocery_app/core/theme/app_tokens.dart';
import 'package:grocery_app/core/utils/validators.dart';
import 'package:grocery_app/core/widgets/form_fields.dart';
import 'package:grocery_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:grocery_app/features/auth/presentation/auth_cubits.dart';
import 'package:grocery_app/features/auth/presentation/widgets/auth_scaffold.dart';

class SignInScreen extends StatelessWidget {
  const SignInScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => SignInCubit(
        context.read<AuthRepository>(),
        context.read<AnalyticsService>(),
      ),
      child: const _SignInView(),
    );
  }
}

class _SignInView extends StatefulWidget {
  const _SignInView();

  @override
  State<_SignInView> createState() => _SignInViewState();
}

class _SignInViewState extends State<_SignInView> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    TextInput.finishAutofillContext();
    unawaited(
      context.read<SignInCubit>().submit(
        email: _email.text,
        password: _password.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;
    return BlocConsumer<SignInCubit, SubmissionState>(
      listenWhen: (previous, current) => current.failure != previous.failure,
      listener: (context, state) {
        if (state.failure case final failure?) {
          showFailureSnackBar(context, failure.message(l10n));
        }
      },
      builder: (context, state) {
        final busy = state.isSubmitting;
        return AuthScaffold(
          title: l10n.signInTitle,
          subtitle: l10n.signInSubtitle,
          child: AutofillGroup(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppTextField(
                    controller: _email,
                    label: l10n.emailLabel,
                    enabled: !busy,
                    prefixIcon: Icons.alternate_email_rounded,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    validator: (value) => Validators.email(value, l10n),
                  ),
                  SizedBox(height: spacing.lg),
                  PasswordField(
                    controller: _password,
                    label: l10n.passwordLabel,
                    enabled: !busy,
                    validator: (value) =>
                        Validators.existingPassword(value, l10n),
                    onFieldSubmitted: (_) => _submit(),
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                      onPressed: busy
                          ? null
                          : () => context.push(AppRoutes.forgotPassword),
                      child: Text(l10n.forgotPassword),
                    ),
                  ),
                  SizedBox(height: spacing.sm),
                  LoadingButton(
                    label: l10n.signInButton,
                    loading: busy,
                    onPressed: _submit,
                  ),
                  SizedBox(height: spacing.lg),
                  AuthSwitchPrompt(
                    prompt: l10n.noAccountPrompt,
                    action: l10n.createAccountLink,
                    onPressed: () => context.go(AppRoutes.signUp),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
