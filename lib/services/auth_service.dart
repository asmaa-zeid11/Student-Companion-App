import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;

import '../models/user_model.dart';

typedef Identity = ({String uid, String email});

// The provider only sees account operations, so tests need no live credentials.
abstract interface class AccountService {
  Stream<Identity?> get sessions;
  Identity? get current;
  Future<Identity> signIn(String email, String password);
  Future<Identity> register(String email, String password);
  Future<UserModel?> load(Identity account);
  Future<void> createProfile(UserModel profile);
  Future<void> edit(UserModel profile, {required UserModel previous});
  Future<void> signOut();
}

class AuthService implements AccountService {
  final _auth = fb.FirebaseAuth.instance;
  final _users = FirebaseFirestore.instance.collection('users');

  Identity _identity(fb.User u) => (uid: u.uid, email: u.email ?? '');

  @override
  Identity? get current {
    final u = _auth.currentUser;
    return u == null ? null : _identity(u);
  }

  @override
  Stream<Identity?> get sessions => _auth.authStateChanges().map(
    (user) => user == null ? null : _identity(user),
  );

  @override
  Future<Identity> signIn(String email, String password) async {
    final result = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return _identity(result.user!);
  }

  @override
  Future<Identity> register(String email, String password) async {
    final result = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return _identity(result.user!);
  }

  @override
  Future<UserModel?> load(Identity account) async {
    final data =
        (await _users
                .doc(account.uid)
                .get(const GetOptions(source: Source.server)))
            .data();
    if (data == null) return null;
    if (data['uid'] != account.uid) {
      throw const FormatException('Profile ID mismatch');
    }
    return UserModel.fromMap({...data, 'email': account.email});
  }

  @override
  Future<void> createProfile(UserModel profile) async {
    // A retry must never replace an existing profile.
    final doc = _users.doc(profile.uid);
    await FirebaseFirestore.instance.runTransaction<void>((tx) async {
      if (!(await tx.get(doc)).exists) tx.set(doc, profile.toMap());
    });
  }

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<void> edit(UserModel profile, {required UserModel previous}) async {
    final doc = _users.doc(profile.uid);
    final changePhoto = profile.photoUrl != previous.photoUrl;
    final patch = {
      if (profile.name != previous.name) 'name': profile.name,
      if (profile.department != previous.department)
        'department': profile.department,
      if (profile.level != previous.level) 'level': profile.level,
      if (changePhoto) 'photoUrl': profile.photoUrl,
    };
    if (!changePhoto) {
      await doc.update(patch);
      return;
    }
    // A second device may have saved a newer photo during this upload.
    await FirebaseFirestore.instance.runTransaction<void>((tx) async {
      final snapshot = await tx.get(doc);
      if (snapshot.data()?['photoUrl'] != previous.photoUrl) {
        throw const PhotoConflict();
      }
      tx.update(doc, patch);
    });
  }
}

class PhotoConflict implements Exception {
  const PhotoConflict();
}
