import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:grocery_app/features/app_status/domain/app_status.dart';
import 'package:grocery_app/features/app_status/domain/app_status_config.dart';

/// Exposes force-update / maintenance state to the router.
class AppStatusCubit extends Cubit<AppStatus> {
  AppStatusCubit({
    required AppStatusRepository repository,
    required int currentBuild,
  }) : _currentBuild = currentBuild,
       _config = repository.current,
       super(repository.current.statusFor(currentBuild)) {
    _subscription = repository.watch().listen((config) {
      _config = config;
      emit(config.statusFor(_currentBuild));
    });
  }

  final int _currentBuild;
  AppStatusConfig _config;
  late final StreamSubscription<AppStatusConfig> _subscription;

  Uri? get storeUrl => _config.storeUrl;

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
