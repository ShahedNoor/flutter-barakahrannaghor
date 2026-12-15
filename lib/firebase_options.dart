import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Generated Firebase options for Barakah Rannaghor (`barakah-rannaghor`).
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(
        'Web platform uses the Next.js Barakah Rannaghor app.',
      );
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        return android;
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBV_OV2IQnszAB-89RU5mxYKUkRj8ft5tI',
    appId: '1:538839364288:android:153dfdf3b3ef4c339ff325',
    messagingSenderId: '538839364288',
    projectId: 'barakah-rannaghor',
    storageBucket: 'barakah-rannaghor.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyAGu7FhQEqLRIf9bLyuZtfzG88LBTbJ1cc',
    appId: '1:538839364288:ios:85b8e3aaa960abab9ff325',
    messagingSenderId: '538839364288',
    projectId: 'barakah-rannaghor',
    storageBucket: 'barakah-rannaghor.firebasestorage.app',
    iosBundleId: 'com.shahednoor.barakahrannaghor',
  );
}
