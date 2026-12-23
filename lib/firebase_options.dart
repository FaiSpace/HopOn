
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase apps.
///
/// Example:
/// ```dart
/// import 'firebase_options.dart';
/// // ...
/// await Firebase.initializeApp(
///   options: DefaultFirebaseOptions.currentPlatform,
/// );
/// ```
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
    apiKey: 'AIzaSyAE0beX5hZK7KSfxhvqub-uGlzQ79E5LHY',
    appId: '1:733728825033:web:f5ac7d80e5d7bd01a57718',
    messagingSenderId: '733728825033',
    projectId: 'hopon-b9dd6',
    authDomain: 'hopon-b9dd6.firebaseapp.com',
    databaseURL: 'https://hopon-b9dd6-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket: 'hopon-b9dd6.firebasestorage.app',
    measurementId: 'G-RFD0HMGE6C',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBbi_LGx2oIcP-Jn4TKGEHp5hJgsbQnVc8',
    appId: '1:733728825033:android:b2fbb404b08718e7a57718',
    messagingSenderId: '733728825033',
    projectId: 'hopon-b9dd6',
    databaseURL: 'https://hopon-b9dd6-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket: 'hopon-b9dd6.firebasestorage.app',
  );
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyD1jUTEZRXr3Ia8gSXejALzorQws4laegM',
    appId: '1:733728825033:ios:4a7d250a22b229eea57718',
    messagingSenderId: '733728825033',
    projectId: 'hopon-b9dd6',
    databaseURL: 'https://hopon-b9dd6-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket: 'hopon-b9dd6.firebasestorage.app',
    iosBundleId: 'my.hopon.hopon',
  );
  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyD1jUTEZRXr3Ia8gSXejALzorQws4laegM',
    appId: '1:733728825033:ios:4a7d250a22b229eea57718',
    messagingSenderId: '733728825033',
    projectId: 'hopon-b9dd6',
    databaseURL: 'https://hopon-b9dd6-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket: 'hopon-b9dd6.firebasestorage.app',
    iosBundleId: 'my.hopon.hopon',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyAE0beX5hZK7KSfxhvqub-uGlzQ79E5LHY',
    appId: '1:733728825033:web:b12e6cbc590b72fea57718',
    messagingSenderId: '733728825033',
    projectId: 'hopon-b9dd6',
    authDomain: 'hopon-b9dd6.firebaseapp.com',
    databaseURL: 'https://hopon-b9dd6-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket: 'hopon-b9dd6.firebasestorage.app',
    measurementId: 'G-FV3NQNGW9R',
  );
}
