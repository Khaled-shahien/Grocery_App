// Generated originally by the FlutterFire CLI for project `nti-project-811dc`
// and trimmed to the supported platforms (Android, iOS).
//
// Regenerate with:
//   flutterfire configure --project=<dev-project> \
//     --out=lib/core/config/firebase/firebase_options_dev.dart \
//     --platforms=android,ios
//
// These values are public client identifiers, not secrets. They must be
// protected with API-key restrictions and App Check (docs/HUMAN_ACTIONS.md).
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;

class DevFirebaseOptions {
  const DevFirebaseOptions._();

  static FirebaseOptions get currentPlatform {
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => android,
      TargetPlatform.iOS => ios,
      _ => throw UnsupportedError(
        'Only Android and iOS are supported (docs/DECISIONS.md D-07).',
      ),
    };
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAFg3zIO_wmrP325_gq7OzQem42BKsvtgc',
    appId: '1:555286530543:android:5f795905a8d8e0373b4e1a',
    messagingSenderId: '555286530543',
    projectId: 'nti-project-811dc',
    storageBucket: 'nti-project-811dc.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyA4W5ImWjDyTmVHHSgikS2hbs8cytQ3Yxk',
    appId: '1:555286530543:ios:88e4391efae72a2d3b4e1a',
    messagingSenderId: '555286530543',
    projectId: 'nti-project-811dc',
    storageBucket: 'nti-project-811dc.firebasestorage.app',
    iosBundleId: 'com.example.groceryApp',
  );
}
