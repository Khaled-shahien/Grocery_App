import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:grocery_app/core/config/app_config.dart';
import 'package:grocery_app/core/config/firebase/firebase_options_dev.dart';

/// Resolves the Firebase project for a flavor.
///
/// TEMPORARY: staging and prod point at the dev project until dedicated
/// Firebase projects exist. Create them, run `flutterfire configure` with
/// `--out=lib/core/config/firebase/firebase_options_<flavor>.dart`, and
/// switch the cases below (docs/HUMAN_ACTIONS.md, "Separate Firebase
/// projects per flavor").
FirebaseOptions firebaseOptionsFor(Flavor flavor) {
  return switch (flavor) {
    Flavor.dev => DevFirebaseOptions.currentPlatform,
    Flavor.staging => DevFirebaseOptions.currentPlatform,
    Flavor.prod => DevFirebaseOptions.currentPlatform,
  };
}
