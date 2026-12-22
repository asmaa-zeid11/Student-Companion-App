import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/avatar_codec.dart';
import '../services/photo_storage.dart';

class _ProfileNotConfirmed implements Exception {}

class AuthProvider extends ChangeNotifier {
  AuthProvider.preview(UserModel user)
    : storage = const FirebasePhotoStorage(),
      _user = user,
      _service = null;

  AuthProvider.live(
    AccountService service, {
    this.storage = const FirebasePhotoStorage(),
  }) : _service = service {
    _starting = true;
    _subscription = service.sessions.listen(
      (identity) {
        if (!_busy && !_closed) _restore(identity);
      },
      onError: (Object error) {
        _starting = false;
        _error = describe(error);
        _notify();
      },
    );
  }

  final AccountService? _service;
  final PhotoStorage storage;
  String? cleanupWarning;
  String? get remotePhoto {
    final u = _user;
    if (u == null || photoPath(u.uid, u.photoUrl) == null) return null;
    return u.photoUrl;
  }

  StreamSubscription<Identity?>? _subscription;
  UserModel? _user;
  UserModel? _pending;
  Uint8List? _photo;
  String? _error;
  bool _starting = false, _busy = false, _closed = false;

  UserModel? get user => _user;
  Uint8List? get photo => _photo;
  String? get error => _error;
  bool get live => _service != null;
  bool get busy => _busy;
  bool get starting => _starting;
  bool get signedIn => _service?.current != null;
  String get email => _service?.current?.email ?? '';
  bool needsDetails = false;

  void _notify() {
    if (!_closed) notifyListeners();
  }

  @override
  void dispose() {
    _closed = true;
    _subscription?.cancel();
    super.dispose();
  }

  static String? validateText(
    String? value, {
    int limit = 120,
    String empty = 'Required field.',
  }) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return empty;
    if (text.length > limit) return 'Use up to $limit characters.';
    return null;
  }

  static String describe(Object e) {
    if (e is PhotoConflict) {
      return 'Your photo changed on another device. Sign in again and retry.';
    }
    if (e is FirebaseException && e.plugin == 'firebase_storage') {
      return 'Photo upload failed. Check the connection, Storage bucket and permissions. Your previous photo is unchanged.';
    }
    if (e is _ProfileNotConfirmed) {
      return 'The server did not confirm these details. Check them and retry.';
    }
    if (e is TimeoutException) {
      return 'No confirmation yet. Check your connection and retry.';
    }
    if (e is! FirebaseException) {
      return 'Something went wrong. Please try again.';
    }
    return switch (e.code) {
      'invalid-credential' ||
      'user-not-found' ||
      'wrong-password' ||
      'invalid-login-credentials' => 'Incorrect email or password.',
      'email-already-in-use' =>
        'This email already has an account. Try signing in.',
      'weak-password' => 'Choose a stronger password.',
      'invalid-email' => 'Enter a valid email address.',
      'user-disabled' => 'This account has been disabled.',
      'operation-not-allowed' =>
        'Enable Email/Password in Firebase Authentication.',
      'permission-denied' =>
        'Firestore denied access. Check the rules for users.',
      'unavailable' ||
      'network-request-failed' => 'Check your internet connection and retry.',
      'too-many-requests' => 'Too many attempts. Wait and try again.',
      _ => 'Firebase error (${e.code}). Please try again.',
    };
  }

  Future<bool> _run(Future<void> Function() action) async {
    if (_busy || _closed) return false;
    _busy = true;
    _error = null;
    _notify();
    try {
      await action();
      return true;
    } catch (e) {
      _error = describe(e);
      return false;
    } finally {
      _busy = false;
      _starting = false;
      if (live && _user?.uid != _service!.current?.uid) {
        _photo = null;
        _user = null;
      }
      _notify();
    }
  }

  // If Auth succeeded but Firestore failed, retry only the profile write.
  Future<void> _load(Identity identity) async {
    final service = _service!;
    if (_pending?.uid == identity.uid) {
      await service
          .createProfile(_pending!)
          .timeout(const Duration(seconds: 18));
      _pending = null;
    }
    final profile = await service
        .load(identity)
        .timeout(const Duration(seconds: 15));
    if (service.current?.uid != identity.uid) return;
    _user = profile;
    _photo = AvatarCodec.decodeLegacy(profile?.photoUrl ?? '');
    needsDetails = profile == null;
  }

  Future<bool> _restore(Identity? identity) => _run(() async {
    _user = null;
    _photo = null;
    needsDetails = false;
    if (_pending?.uid != identity?.uid) _pending = null;
    if (identity != null) await _load(identity);
  });

  Future<bool> retry() => _restore(_service!.current);

  Future<bool> login(String email, String password) => _run(() async {
    final account = await _service!.signIn(email.trim(), password);
    await _load(account);
  });

  Future<bool> register({
    required String email,
    required String password,
    required String name,
    required String department,
    required String level,
  }) => _run(() async {
    final account = await _service!.register(email.trim(), password);
    await _saveNew(account, name, department, level);
  });

  Future<bool> complete(String name, String department, String level) =>
      _run(() async {
        await _saveNew(_service!.current!, name, department, level);
      });

  Future<void> _saveNew(
    Identity id,
    String name,
    String department,
    String level,
  ) async {
    _pending = UserModel(
      uid: id.uid,
      email: id.email,
      name: name.trim(),
      department: department.trim(),
      level: level.trim(),
    );
    await _load(id);
  }

  Future<bool> updateProfile({
    required String name,
    required String department,
    required String level,
    required Uint8List? photo,
    bool removePhoto = false,
    bool migratePhoto = false,
  }) => _run(() async {
    cleanupWarning = null;
    final current = _user!;
    final service = _service;
    final owner = service?.current;
    if (live && (owner == null || owner.uid != current.uid)) {
      throw _ProfileNotConfirmed();
    }
    String? uploaded;
    var url = current.photoUrl;
    if (live && removePhoto) {
      url = '';
    } else if (live &&
        photo != null &&
        (migratePhoto || !listEquals(_photo, photo))) {
      AvatarCodec.validate(photo);
      uploaded = await storage.upload(current.uid, photo);
      if (photoPath(current.uid, uploaded) == null) {
        throw _ProfileNotConfirmed();
      }
      url = uploaded;
    }
    final updated = UserModel(
      uid: current.uid,
      email: current.email,
      name: name.trim(),
      department: department.trim(),
      level: level.trim(),
      photoUrl: url,
    );
    final changed =
        current.photoUrl != updated.photoUrl ||
        current.level != updated.level ||
        current.name != updated.name ||
        current.department != updated.department;
    if (service != null && owner != null && changed) {
      if (service.current?.uid != current.uid) throw _ProfileNotConfirmed();
      try {
        await service
            .edit(updated, previous: current)
            .timeout(const Duration(seconds: 18));
      } catch (e) {
        // Unknown commit status (timeouts, disconnects) must not break a valid link.
        if (uploaded != null &&
            (e is PhotoConflict ||
                (e is FirebaseException && e.code == 'permission-denied'))) {
          await _cleanup(current.uid, uploaded);
        }
        rethrow;
      }
      // AuthService.load explicitly reads Firestore from Source.server.
      final confirmed = await service
          .load(owner)
          .timeout(const Duration(seconds: 15));
      if (confirmed == null ||
          service.current?.uid != current.uid ||
          confirmed.uid != current.uid ||
          (current.photoUrl != updated.photoUrl &&
              confirmed.photoUrl != updated.photoUrl) ||
          (current.level != updated.level &&
              confirmed.level != updated.level) ||
          (current.name != updated.name && confirmed.name != updated.name) ||
          (current.department != updated.department &&
              confirmed.department != updated.department)) {
        throw _ProfileNotConfirmed();
      }
      _user = confirmed;
      if (current.photoUrl != updated.photoUrl &&
          photoPath(current.uid, current.photoUrl) != null) {
        await _cleanup(current.uid, current.photoUrl);
      }
    } else {
      _user = updated;
    }
    _photo = live ? AvatarCodec.decodeLegacy(_user!.photoUrl) : photo;
  });

  Future<void> _cleanup(String uid, String url) async {
    try {
      await storage.remove(uid, url).timeout(const Duration(seconds: 10));
    } catch (_) {
      cleanupWarning = 'An unused photo may still be in Storage. Please contact the project owner.';
    }
  }

  Future<bool> signOut() => _run(() async {
    if (live) await _service!.signOut();
    _user = null;
    _pending = null;
    _photo = null;
    needsDetails = false;
  });
}
