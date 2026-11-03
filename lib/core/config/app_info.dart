import 'package:equatable/equatable.dart';

/// Version information read once at startup (from `package_info_plus`).
class AppInfo extends Equatable {
  const AppInfo({required this.version, required this.buildNumber});

  final String version;
  final String buildNumber;

  /// Numeric build, used for force-update checks. 0 when unparsable.
  int get build => int.tryParse(buildNumber) ?? 0;

  @override
  List<Object?> get props => [version, buildNumber];
}
