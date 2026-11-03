import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';
import 'package:grocery_app/core/config/app_config.dart';

/// Activates Firebase App Check so Auth/Firestore only accept requests from
/// genuine builds of this app.
///
/// * prod release builds: Play Integrity (Android) and App Attest with
///   DeviceCheck fallback (iOS);
/// * dev/staging and any debug build: debug providers. Their debug token is
///   printed to the device log on first launch and must be registered in the
///   Firebase console (docs/HUMAN_ACTIONS.md). Staging uses debug because
///   sideloaded/App-Distribution builds cannot pass Play Integrity.
///
/// Activation only attaches tokens; requests are rejected only once
/// *enforcement* is switched on in the console (a deliberate human step).
Future<void> activateAppCheck(FirebaseAppCheck appCheck, Flavor flavor) async {
  final useAttestation = flavor == Flavor.prod && !kDebugMode;
  await appCheck.activate(
    providerAndroid: useAttestation
        ? const AndroidPlayIntegrityProvider()
        : const AndroidDebugProvider(),
    providerApple: useAttestation
        ? const AppleAppAttestWithDeviceCheckFallbackProvider()
        : const AppleDebugProvider(),
  );
  await appCheck.setTokenAutoRefreshEnabled(true);
}
