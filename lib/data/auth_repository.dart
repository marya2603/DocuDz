import 'package:firebase_auth/firebase_auth.dart';

class AppUser {
  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    this.createdAt,
  });
  final String uid;
  final String name;
  final String email;
  final DateTime? createdAt;
}

abstract class AuthRepository {
  AppUser? get currentUser;
  Stream<AppUser?> get changes;
  Future<void> signUp(String name, String email, String password);
  Future<void> login(String email, String password);
  Future<void> logout();
}

class FirebaseAuthRepository implements AuthRepository {
  final _auth = FirebaseAuth.instance;

  AppUser? _map(User? u) => u == null
      ? null
          : AppUser(
          uid: u.uid,
          name: u.displayName ?? '',
          email: u.email ?? '',
          createdAt: u.metadata.creationTime,
        );

  @override
  AppUser? get currentUser => _map(_auth.currentUser);

  @override
  Stream<AppUser?> get changes => _auth.userChanges().map(_map);

  @override
  Future<void> signUp(String name, String email, String password) async {
    final cred = await _auth.createUserWithEmailAndPassword(
        email: email, password: password);
    await cred.user?.updateDisplayName(name);
  }

  @override
  Future<void> login(String email, String password) =>
      _auth.signInWithEmailAndPassword(email: email, password: password);

  @override
  Future<void> logout() => _auth.signOut();
}

/// For tests and screenshots (Firebase can't start in tests).
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository([this._user]);
  AppUser? _user;

  @override
  AppUser? get currentUser => _user;
  @override
  Stream<AppUser?> get changes => const Stream.empty();
  @override
    Future<void> signUp(String name, String email, String password) async =>
      _user = AppUser(
          uid: 'fake', name: name, email: email, createdAt: DateTime.now());
  @override
  Future<void> login(String email, String password) async =>
      _user = AppUser(
          uid: 'fake', name: 'Test', email: email, createdAt: DateTime.now());
  @override
  Future<void> logout() async => _user = null;
}