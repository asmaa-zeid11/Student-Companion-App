import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../firebase_options.dart';

const useEmulators = bool.fromEnvironment('USE_EMULATORS');
const demoId = 'demo-student-companion';
const demoBucket = 'demo-student-companion.firebasestorage.app';

Future<void> initializeStudentFirebase() async {
  if (useEmulators && !kIsWeb) {
    throw UnsupportedError('Use Chrome for the isolated local Firebase demo.');
  }
  const host = '127.0.0.1';
  const demoOptions = FirebaseOptions(
    apiKey: 'demo-api-key',
    appId: '1:123456789:web:123456789abc',
    messagingSenderId: '123456789',
    projectId: demoId,
    storageBucket: demoBucket,
    authDomain: 'demo-student-companion.firebaseapp.com',
  );
  await Firebase.initializeApp(
    options: useEmulators
        ? demoOptions
        : DefaultFirebaseOptions.currentPlatform,
  );
  if (useEmulators) {
    await FirebaseAuth.instance.useAuthEmulator(host, 9099);
    FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
    await FirebaseStorage.instance.useStorageEmulator(host, 9199);
  }
}
