import 'package:flutter/foundation.dart';
import '../models/account.dart';
import 'job_store.dart';
import 'local_database.dart';

class AuthController extends ChangeNotifier {
  AuthController(this.db, this.store) {
    _user = db.restoreSession();
    store.switchUser(_user);
  }

  final LocalDatabase db;
  final JobStore store;
  AppUser? _user;
  AppUser? get user => _user;
  bool get signedIn => _user != null;

  Future<void> signIn(String email, String password) async {
    final user = await db.authenticate(email, password);
    _user = user;
    store.switchUser(user);
    notifyListeners();
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    final user = await db.register(
      name: name,
      email: email,
      password: password,
      role: role,
    );
    _user = user;
    store.switchUser(user);
    notifyListeners();
  }

  Future<void> signOut() async {
    await db.clearSession();
    _user = null;
    store.switchUser(null);
    notifyListeners();
  }

  Future<void> deleteAccount(String password) async {
    final current = _user;
    if (current == null) return;
    await db.deleteAccount(current.id, password);
    _user = null;
    store.switchUser(null);
    notifyListeners();
  }
}
