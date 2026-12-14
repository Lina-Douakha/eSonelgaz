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
          'DefaultFirebaseOptions have not been configured for linux',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBRKoAGXDQTWYb9WekWP98kgGWtVaDC05Q',
    appId: '1:1051075506822:web:dfe4f21f13e2cdb785d707',
    messagingSenderId: '1051075506822',
    projectId: 'sonelgazreclamation',
    authDomain: 'sonelgazreclamation.firebaseapp.com',
    storageBucket: 'sonelgazreclamation.firebasestorage.app',
    measurementId: 'G-WGTKQ4PF3M',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBvqtpLOIOKst5r2nGN7sDYKhzS93IKk_w',
    appId: '1:1051075506822:android:60dda9c2f29cba4685d707',
    messagingSenderId: '1051075506822',
    projectId: 'sonelgazreclamation',
    storageBucket: 'sonelgazreclamation.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyAmnlIGfE7eAXMxfiCYi6yuI6gHJySnPIc',
    appId: '1:1051075506822:ios:59ced485e51a6ab585d707',
    messagingSenderId: '1051075506822',
    projectId: 'sonelgazreclamation',
    storageBucket: 'sonelgazreclamation.firebasestorage.app',
    iosBundleId: 'com.example.sonelgazreclamation',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyAmnlIGfE7eAXMxfiCYi6yuI6gHJySnPIc',
    appId: '1:1051075506822:ios:59ced485e51a6ab585d707',
    messagingSenderId: '1051075506822',
    projectId: 'sonelgazreclamation',
    storageBucket: 'sonelgazreclamation.firebasestorage.app',
    iosBundleId: 'com.example.sonelgazreclamation',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyBRKoAGXDQTWYb9WekWP98kgGWtVaDC05Q',
    appId: '1:1051075506822:web:067e912ea3e4aa0785d707',
    messagingSenderId: '1051075506822',
    projectId: 'sonelgazreclamation',
    authDomain: 'sonelgazreclamation.firebaseapp.com',
    storageBucket: 'sonelgazreclamation.firebasestorage.app',
    measurementId: 'G-8SRDD7G7TV',
  );
}