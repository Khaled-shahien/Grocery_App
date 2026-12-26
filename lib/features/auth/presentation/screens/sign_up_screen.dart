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
import 'package:grocery_app/core/widgets/snack_bars.dart';
import 'package:grocery_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:grocery_app/features/auth/presentation/auth_cubits.dart';
import 'package:grocery_app/features/auth/presentation/widgets/auth_scaffold.dart';

class SignUpScreen extends StatelessWidget {
  const SignUpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => SignUpCubit(
        context.read<AuthRepository>(),
        context.read<AnalyticsService>(),
      ),
      child: const _SignUpView(),
    );
  }
}

class _SignUpView extends StatefulWidget {
  const _SignUpView();

  @override
  State<_SignUpView> createState() => _SignUpViewState();
}

class _SignUpViewState extends State<_SignUpView> {
  final _formKey = GlobalKey<FormState>();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    TextInput.finishAutofillContext();
    unawaited(
      context.read<SignUpCubit>().submit(
        firstName: _firstName.text,
        lastName: _lastName.text,
        email: _email.text,
        password: _password.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;
    return BlocConsumer<SignUpCubit, SubmissionState>(
      listenWhen: (previous, current) => current.status != previous.status,
      listener: (context, state) {
        switch (state.status) {
          case SubmissionStatus.success:
            context.go(AppRoutes.welcome);
          case SubmissionStatus.failure:
            showSnackBar(context, state.failure!.message(l10n));
          case SubmissionStatus.idle || SubmissionStatus.submitting:
            break;
        }
      },
      builder: (context, state) {
        final busy = state.isSubmitting;
        final firstName = AppTextField(
          controller: _firstName,
          label: l10n.firstNameLabel,
          enabled: !busy,
          maxLength: Validators.maxNameLength,
          textCapitalization: TextCapitalization.words,
          autofillHints: const [AutofillHints.givenName],
          validator: (value) => Validators.firstName(value, l10n),
        );
        final lastName = AppTextField(
          controller: _lastName,
          label: l10n.lastNameLabel,
          enabled: !busy,
          maxLength: Validators.maxNameLength,
          textCapitalization: TextCapitalization.words,
          autofillHints: const [AutofillHints.familyName],
          validator: (value) => Validators.lastName(value, l10n),
        );

        return AuthScaffold(
          title: l10n.signUpTitle,
          subtitle: l10n.signUpSubtitle,
          showBackButton: Navigator.of(context).canPop(),
          child: AutofillGroup(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Side by side when there is room, stacked otherwise
                  // (narrow phones, large text).
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final textScale = MediaQuery.textScalerOf(
                        context,
                      ).scale(1);
                      if (constraints.maxWidth / textScale < 360) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            firstName,
                            SizedBox(height: spacing.lg),
                            lastName,
                          ],
                        );
                      }
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: firstName),
                          SizedBox(width: spacing.md),
                          Expanded(child: lastName),
                        ],
                      );
                    },
                  ),
                  SizedBox(height: spacing.lg),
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
                    helperText: l10n.passwordHelper,
                    isNewPassword: true,
                    enabled: !busy,
                    validator: (value) => Validators.newPassword(value, l10n),
                    onFieldSubmitted: (_) => _submit(),
                  ),
                  SizedBox(height: spacing.xl),
                  LoadingButton(
                    label: l10n.signUpButton,
                    loading: busy,
                    onPressed: _submit,
                  ),
                  SizedBox(height: spacing.lg),
                  AuthSwitchPrompt(
                    prompt: l10n.haveAccountPrompt,
                    action: l10n.signInLink,
                    onPressed: () => context.pushReplacement(AppRoutes.login),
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
