import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project/firebase_options.dart';

void main() {
  test('Android Firebase matches the team package and the web project', () {
    final json = jsonDecode(
      File('android/app/google-services.json').readAsStringSync(),
    );
    const packageName = 'com.example.flutter_application_1';
    final client = (json['client'] as List).singleWhere(
      (entry) =>
          entry['client_info']['android_client_info']['package_name'] ==
          packageName,
    );
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(gradle, contains('applicationId = "$packageName"'));
    expect(gradle, contains('namespace = "$packageName"'));
    expect(gradle, contains('id("com.google.gms.google-services")'));
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    try {
      final android = DefaultFirebaseOptions.currentPlatform;
      expect(android.appId, client['client_info']['mobilesdk_app_id']);
      expect(android.apiKey == client['api_key'][0]['current_key'], isTrue);
      expect(android.messagingSenderId, json['project_info']['project_number']);
      expect(android.storageBucket, json['project_info']['storage_bucket']);
      expect(android.projectId, json['project_info']['project_id']);
      expect(android.projectId, DefaultFirebaseOptions.web.projectId);
      expect(android.appId, isNot(DefaultFirebaseOptions.web.appId));
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
