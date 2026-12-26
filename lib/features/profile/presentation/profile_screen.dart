import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:grocery_app/app/router/app_routes.dart';
import 'package:grocery_app/core/config/app_config.dart';
import 'package:grocery_app/core/config/app_info.dart';
import 'package:grocery_app/core/l10n/l10n.dart';
import 'package:grocery_app/core/presentation/submission_state.dart';
import 'package:grocery_app/core/theme/app_tokens.dart';
import 'package:grocery_app/core/utils/validators.dart';
import 'package:grocery_app/core/widgets/form_fields.dart';
import 'package:grocery_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:grocery_app/features/auth/presentation/session/session_cubit.dart';
import 'package:grocery_app/features/profile/presentation/account_cubit.dart';
import 'package:grocery_app/features/settings/settings_cubit.dart';
import 'package:url_launcher/url_launcher.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => AccountCubit(
        authRepository: context.read<AuthRepository>(),
        profileRepository: context.read<ProfileRepository>(),
        session: context.read<SessionCubit>(),
      ),
      child: const _ProfileView(),
    );
  }
}

class _ProfileView extends StatelessWidget {
  const _ProfileView();

  void _onAccountState(BuildContext context, AccountState state) {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    final submission = state.submission;
    if (submission.failure case final failure?) {
      messenger.showSnackBar(SnackBar(content: Text(failure.message(l10n))));
      return;
    }
    if (submission.status != SubmissionStatus.success) return;
    final user = context.read<SessionCubit>().state.user;
    final message = switch (state.action) {
      AccountAction.resendVerification => l10n.verificationSent(
        user?.email ?? '',
      ),
      // When it is verified, the badge above says so.
      AccountAction.refreshVerification when !(user?.emailVerified ?? true) =>
        l10n.stillNotVerified,
      AccountAction.updateName => l10n.nameUpdated,
      AccountAction.deleteAccount => l10n.accountDeleted,
      _ => null,
    };
    if (message != null) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;
    final signedIn = context.select<SessionCubit, bool>(
      (cubit) => cubit.state.uid != null,
    );
    return BlocListener<AccountCubit, AccountState>(
      listenWhen: (previous, current) =>
          previous.submission != current.submission,
      listener: _onAccountState,
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.profileTitle)),
        body: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: spacing.maxContentWidth),
            child: ListView(
              // Back at the top when the account changes: that is the news.
              key: ValueKey(signedIn),
              padding: EdgeInsets.only(bottom: spacing.xxl),
              children: [
                if (signedIn) const _ProfileHeader() else const _GuestHeader(),
                _SectionTitle(l10n.settingsSection),
                const _LanguageTile(),
                const _ThemeTile(),
                const _ConsentTile(),
                _SectionTitle(l10n.aboutSection),
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: Text(l10n.privacyPolicy),
                  onTap: () => _openPrivacyPolicy(context),
                ),
                const _AboutTile(),
                if (signedIn) ...[
                  _SectionTitle(l10n.accountSection),
                  const _SignOutTile(),
                  const _DeleteAccountTile(),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openPrivacyPolicy(BuildContext context) async {
    final url = context.read<AppConfig>().privacyPolicyUrl;
    if (url != null &&
        await launchUrl(url, mode: LaunchMode.externalApplication)) {
      return;
    }
    if (context.mounted) unawaited(context.push(AppRoutes.privacy));
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        spacing.lg,
        spacing.xl,
        spacing.lg,
        spacing.xs,
      ),
      child: Semantics(
        header: true,
        child: Text(
          title,
          style: context.textTheme.labelLarge?.copyWith(
            color: context.colorScheme.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

/// For someone without an account: what they have, and what an account adds.
class _GuestHeader extends StatelessWidget {
  const _GuestHeader();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;
    return Padding(
      padding: EdgeInsets.all(spacing.lg),
      child: Card(
        child: Padding(
          padding: EdgeInsets.all(spacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.guestTitle,
                style: context.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: spacing.xs),
              Text(
                l10n.guestBody,
                style: context.textTheme.bodyMedium?.copyWith(
                  color: context.colorScheme.onSurfaceVariant,
                ),
              ),
              SizedBox(height: spacing.lg),
              FilledButton(
                onPressed: () => context.push(AppRoutes.signUp),
                child: Text(l10n.createAccountLink),
              ),
              SizedBox(height: spacing.sm),
              OutlinedButton(
                onPressed: () => context.push(AppRoutes.login),
                child: Text(l10n.onboardingHaveAccount),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;
    final session = context.watch<SessionCubit>().state;
    final account = context.watch<AccountCubit>().state;
    final user = session.user;
    final profile = session.profile;
    final name = profile?.fullName.isNotEmpty ?? false
        ? profile!.fullName
        : session.displayName;
    final initials = name.isEmpty ? '?' : name.characters.first.toUpperCase();
    final verified = user?.emailVerified ?? false;
    final colors = context.colors;

    return Padding(
      padding: EdgeInsets.all(spacing.lg),
      child: Card(
        child: Padding(
          padding: EdgeInsets.all(spacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ExcludeSemantics(
                    child: CircleAvatar(
                      radius: 28,
                      child: Text(
                        initials,
                        style: context.textTheme.titleLarge,
                      ),
                    ),
                  ),
                  SizedBox(width: spacing.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: context.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          // Breaks after the @ when it needs a second line.
                          (user?.email ?? '').replaceFirst('@', '@\u200B'),
                          semanticsLabel: user?.email,
                          style: context.textTheme.bodyMedium?.copyWith(
                            color: context.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.editName,
                    onPressed: profile == null
                        ? null
                        : () => _editName(
                            context,
                            profile.firstName,
                            profile.lastName,
                          ),
                    icon: const Icon(Icons.edit_outlined),
                  ),
                ],
              ),
              SizedBox(height: spacing.md),
              // Real verification state (the old badge always said
              // "Verified", audit M-08). Icon + text, not color alone.
              Chip(
                avatar: Icon(
                  verified
                      ? Icons.verified_rounded
                      : Icons.mark_email_unread_outlined,
                  color: verified
                      ? colors.onSuccessContainer
                      : colors.onWarningContainer,
                ),
                label: Text(
                  verified ? l10n.emailVerified : l10n.emailNotVerified,
                ),
                labelStyle: TextStyle(
                  color: verified
                      ? colors.onSuccessContainer
                      : colors.onWarningContainer,
                ),
                backgroundColor: verified
                    ? colors.successContainer
                    : colors.warningContainer,
                side: BorderSide.none,
              ),
              if (!verified) ...[
                SizedBox(height: spacing.sm),
                Wrap(
                  spacing: spacing.sm,
                  children: [
                    TextButton(
                      onPressed: account.submission.isSubmitting
                          ? null
                          : context.read<AccountCubit>().resendVerification,
                      child: Text(l10n.resendVerification),
                    ),
                    TextButton(
                      onPressed: account.submission.isSubmitting
                          ? null
                          : context.read<AccountCubit>().refreshVerification,
                      child: Text(l10n.refreshVerification),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _editName(
    BuildContext context,
    String first,
    String last,
  ) async {
    final cubit = context.read<AccountCubit>();
    final result = await showDialog<(String, String)>(
      context: context,
      builder: (_) => _EditNameDialog(firstName: first, lastName: last),
    );
    if (result != null) {
      await cubit.updateName(firstName: result.$1, lastName: result.$2);
    }
  }
}

class _EditNameDialog extends StatefulWidget {
  const _EditNameDialog({required this.firstName, required this.lastName});

  final String firstName;
  final String lastName;

  @override
  State<_EditNameDialog> createState() => _EditNameDialogState();
}

class _EditNameDialogState extends State<_EditNameDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _first = TextEditingController(text: widget.firstName);
  late final _last = TextEditingController(text: widget.lastName);

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.editName),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppTextField(
              controller: _first,
              label: l10n.firstNameLabel,
              maxLength: Validators.maxNameLength,
              textCapitalization: TextCapitalization.words,
              validator: (value) => Validators.firstName(value, l10n),
            ),
            SizedBox(height: context.spacing.md),
            AppTextField(
              controller: _last,
              label: l10n.lastNameLabel,
              maxLength: Validators.maxNameLength,
              textInputAction: TextInputAction.done,
              textCapitalization: TextCapitalization.words,
              validator: (value) => Validators.lastName(value, l10n),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState?.validate() ?? false) {
              Navigator.of(
                context,
              ).pop((_first.text.trim(), _last.text.trim()));
            }
          },
          child: Text(l10n.save),
        ),
      ],
    );
  }
}

class _LanguageTile extends StatelessWidget {
  const _LanguageTile();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = context.select<SettingsCubit, Locale?>(
      (cubit) => cubit.state.locale,
    );
    String label(String? code) => switch (code) {
      'en' => l10n.languageEnglish,
      'ar' => l10n.languageArabic,
      _ => l10n.languageSystem,
    };
    return ListTile(
      leading: const Icon(Icons.language_rounded),
      title: Text(l10n.language),
      subtitle: Text(label(locale?.languageCode)),
      onTap: () async {
        final cubit = context.read<SettingsCubit>();
        final selected = await _choose<String?>(
          context,
          title: l10n.language,
          current: locale?.languageCode,
          options: const [null, 'en', 'ar'],
          labelOf: label,
        );
        if (selected case (final code,)) {
          await cubit.setLocale(code == null ? null : Locale(code));
        }
      },
    );
  }
}

class _ThemeTile extends StatelessWidget {
  const _ThemeTile();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final mode = context.select<SettingsCubit, ThemeMode>(
      (cubit) => cubit.state.themeMode,
    );
    String label(ThemeMode mode) => switch (mode) {
      ThemeMode.light => l10n.themeLight,
      ThemeMode.dark => l10n.themeDark,
      ThemeMode.system => l10n.themeSystem,
    };
    return ListTile(
      leading: const Icon(Icons.dark_mode_outlined),
      title: Text(l10n.theme),
      subtitle: Text(label(mode)),
      onTap: () async {
        final cubit = context.read<SettingsCubit>();
        final selected = await _choose<ThemeMode>(
          context,
          title: l10n.theme,
          current: mode,
          options: ThemeMode.values,
          labelOf: label,
        );
        if (selected case (final mode,)) await cubit.setThemeMode(mode);
      },
    );
  }
}

/// Radio-list dialog. Returns a 1-tuple so a `null` option can be chosen.
Future<(T,)?> _choose<T>(
  BuildContext context, {
  required String title,
  required T current,
  required List<T> options,
  required String Function(T) labelOf,
}) {
  return showDialog<(T,)>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(title),
      children: [
        RadioGroup<T>(
          groupValue: current,
          onChanged: (value) => Navigator.of(context).pop((value as T,)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final option in options)
                RadioListTile<T>(value: option, title: Text(labelOf(option))),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ConsentTile extends StatelessWidget {
  const _ConsentTile();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final consent = context.select<SettingsCubit, bool>(
      (cubit) => cubit.state.analyticsConsent ?? false,
    );
    return SwitchListTile(
      secondary: const Icon(Icons.insights_outlined),
      title: Text(l10n.analyticsConsentTitle),
      subtitle: Text(l10n.analyticsConsentSubtitle),
      value: consent,
      onChanged: (granted) =>
          context.read<SettingsCubit>().setAnalyticsConsent(granted: granted),
    );
  }
}

class _AboutTile extends StatelessWidget {
  const _AboutTile();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final info = context.read<AppInfo>();
    final supportEmail = context.read<AppConfig>().supportEmail;
    final version = l10n.appVersion(info.version, info.buildNumber);
    return ListTile(
      leading: const Icon(Icons.info_outline_rounded),
      title: Text(l10n.aboutApp),
      subtitle: Text(version),
      onTap: () => showAboutDialog(
        context: context,
        applicationName: l10n.appTitle,
        applicationVersion: version,
        children: [
          if (supportEmail != null)
            TextButton.icon(
              onPressed: () =>
                  launchUrl(Uri(scheme: 'mailto', path: supportEmail)),
              icon: const Icon(Icons.mail_outline_rounded),
              label: Text(l10n.contactSupport),
            ),
        ],
      ),
    );
  }
}

class _SignOutTile extends StatelessWidget {
  const _SignOutTile();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListTile(
      leading: const Icon(Icons.logout_rounded),
      title: Text(l10n.signOut),
      onTap: () async {
        final cubit = context.read<AccountCubit>();
        final messenger = ScaffoldMessenger.of(context);
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(l10n.signOutConfirmTitle),
            content: Text(l10n.signOutConfirmBody),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(l10n.signOut),
              ),
            ],
          ),
        );
        if (!(confirmed ?? false)) return;
        // An "Undo" on screen belongs to the lists of this account.
        messenger.clearSnackBars();
        await cubit.signOut();
      },
    );
  }
}

/// In-app account deletion, required by both stores when sign-up exists.
class _DeleteAccountTile extends StatelessWidget {
  const _DeleteAccountTile();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    return ListTile(
      leading: Icon(Icons.delete_forever_outlined, color: scheme.error),
      title: Text(l10n.deleteAccount, style: TextStyle(color: scheme.error)),
      onTap: () async {
        final cubit = context.read<AccountCubit>();
        final password = await showDialog<String>(
          context: context,
          builder: (_) => const _DeleteAccountDialog(),
        );
        if (password != null) await cubit.deleteAccount(password);
      },
    );
  }
}

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog();

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    return AlertDialog(
      icon: Icon(Icons.warning_amber_rounded, color: scheme.error),
      title: Text(l10n.deleteAccountTitle),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.deleteAccountBody),
              SizedBox(height: context.spacing.lg),
              PasswordField(
                controller: _password,
                label: l10n.passwordLabel,
                validator: (value) => Validators.existingPassword(value, l10n),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: scheme.error,
            foregroundColor: scheme.onError,
          ),
          onPressed: () {
            if (_formKey.currentState?.validate() ?? false) {
              Navigator.of(context).pop(_password.text);
            }
          },
          child: Text(l10n.deleteAccountConfirm),
        ),
      ],
    );
  }
}
