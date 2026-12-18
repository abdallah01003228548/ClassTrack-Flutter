import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Placeholder Firebase options.
///
/// Run `flutterfire configure` in the project root to generate the real
/// values for your Firebase project; the FlutterFire CLI overwrites this
/// file. Until then every value below is `REPLACE_ME` and `main.dart`
/// shows the setup instructions instead of starting the app.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(
        'DefaultFirebaseOptions have not been configured for web. '
        'Run `flutterfire configure` to generate them.',
      );
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for '
          '$defaultTargetPlatform. Run `flutterfire configure` to '
          'generate them.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyA9yJp0OjJD3WrvAe82Cqa7tdJJUN7ZFwk',
    appId: '1:765875213837:android:49b9b0a01ce436b462e744',
    messagingSenderId: '765875213837',
    projectId: 'classtrack-abdallah-20231508',
    storageBucket: 'classtrack-abdallah-20231508.firebasestorage.app',
  );
}
