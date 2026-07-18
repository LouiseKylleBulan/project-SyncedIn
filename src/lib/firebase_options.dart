import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDeiieXCZas4yxtgMnfKITT7FJOYWJ7TH8',
    appId: '1:415420313158:web:d28d3ee52e71ee9c322447',
    messagingSenderId: '415420313158',
    projectId: 'syncedin-e9c0d',
    authDomain: 'syncedin-e9c0d.firebaseapp.com',
    storageBucket: 'syncedin-e9c0d.firebasestorage.app',
    measurementId: 'G-5HHQGC17Y1',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDFGxSzojfDCRWKu2rXLQO9WFOYI0X4YfI',
    appId: '1:415420313158:android:0e31b5a576a2626c322447',
    messagingSenderId: '415420313158',
    projectId: 'syncedin-e9c0d',
    storageBucket: 'syncedin-e9c0d.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDYwCYOrReh2-e_UcrJJSnwt_7yqAYCfGQ',
    appId: '1:415420313158:ios:7e0c97e1196618d8322447',
    messagingSenderId: '415420313158',
    projectId: 'syncedin-e9c0d',
    storageBucket: 'syncedin-e9c0d.firebasestorage.app',
    iosBundleId: 'com.example.geminiDemo',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyDYwCYOrReh2-e_UcrJJSnwt_7yqAYCfGQ',
    appId: '1:415420313158:ios:7e0c97e1196618d8322447',
    messagingSenderId: '415420313158',
    projectId: 'syncedin-e9c0d',
    storageBucket: 'syncedin-e9c0d.firebasestorage.app',
    iosBundleId: 'com.example.geminiDemo',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyDeiieXCZas4yxtgMnfKITT7FJOYWJ7TH8',
    appId: '1:415420313158:web:1f24c1c1039caed6322447',
    messagingSenderId: '415420313158',
    projectId: 'syncedin-e9c0d',
    authDomain: 'syncedin-e9c0d.firebaseapp.com',
    storageBucket: 'syncedin-e9c0d.firebasestorage.app',
    measurementId: 'G-453BW6CY7T',
  );
}
