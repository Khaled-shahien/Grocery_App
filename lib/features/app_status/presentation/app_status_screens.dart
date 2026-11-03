import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:grocery_app/core/l10n/l10n.dart';
import 'package:grocery_app/core/widgets/state_views.dart';
import 'package:grocery_app/features/app_status/presentation/app_status_cubit.dart';
import 'package:url_launcher/url_launcher.dart';

class UpdateRequiredScreen extends StatelessWidget {
  const UpdateRequiredScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final storeUrl = context.read<AppStatusCubit>().storeUrl;
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: MessageView(
          icon: Icons.system_update_rounded,
          title: l10n.updateRequiredTitle,
          message: l10n.updateRequiredBody,
          action: storeUrl == null
              ? null
              : FilledButton(
                  onPressed: () =>
                      launchUrl(storeUrl, mode: LaunchMode.externalApplication),
                  child: Text(l10n.updateNow),
                ),
        ),
      ),
    );
  }
}

class MaintenanceScreen extends StatelessWidget {
  const MaintenanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: MessageView(
          icon: Icons.construction_rounded,
          title: l10n.maintenanceTitle,
          message: l10n.maintenanceBody,
        ),
      ),
    );
  }
}
