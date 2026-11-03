import 'package:equatable/equatable.dart';
import 'package:grocery_app/features/app_status/domain/app_status.dart';

/// Remote switches for force-update and maintenance mode.
class AppStatusConfig extends Equatable {
  const AppStatusConfig({
    this.minSupportedBuild = 0,
    this.maintenanceMode = false,
    this.storeUrl,
  });

  final int minSupportedBuild;
  final bool maintenanceMode;

  /// Store listing for the current platform (used by "Update now").
  final Uri? storeUrl;

  AppStatus statusFor(int currentBuild) {
    if (maintenanceMode) return AppStatus.maintenance;
    if (currentBuild > 0 && currentBuild < minSupportedBuild) {
      return AppStatus.updateRequired;
    }
    return AppStatus.ok;
  }

  @override
  List<Object?> get props => [minSupportedBuild, maintenanceMode, storeUrl];
}

abstract interface class AppStatusRepository {
  /// Applies settings and in-app defaults. Fast (no network); never throws.
  Future<void> initialize();

  /// Last activated values (defaults until a fetch succeeds). Never throws.
  AppStatusConfig get current;

  /// Fetches and activates new values in the background; emits on change
  /// (including real-time Remote Config updates). Never errors.
  Stream<AppStatusConfig> watch();
}
