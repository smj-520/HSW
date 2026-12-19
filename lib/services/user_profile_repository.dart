import 'package:firebase_database/firebase_database.dart';

import '../utils/email_uniqueness.dart';

class UserProfileRepository {
  UserProfileRepository({FirebaseDatabase? database})
      : _users = (database ?? FirebaseDatabase.instance).ref('users');

  final DatabaseReference _users;

  static String _isoUtcNow() => DateTime.now().toUtc().toIso8601String();

  Future<void> saveNewUserProfile({
    required String uid,
    required String displayName,
    required String email,
    required String phoneE164,
    required String countryIso,
    required String role,
  }) async {
    final normalized = normalizeAccountEmail(email);
    if (await emailTakenInDatabase(normalized, exceptUid: uid)) {
      throw StateError(kEmailAlreadyRegistered);
    }
    await _users.child(uid).set({
      'displayName': displayName,
      'email': normalized,
      'phoneE164': phoneE164,
      'countryIso': countryIso,
      'role': role,
      'createdAt': _isoUtcNow(),
      'hasPassword': true,
      'passwordUpdatedAt': _isoUtcNow(),
    });
  }

  Future<bool> emailTakenInDatabase(
    String email, {
    String? exceptUid,
  }) async {
    final key = normalizeAccountEmail(email);
    if (key.isEmpty) return false;
    try {
      final snapshot = await _users.get();
      final value = snapshot.value;
      if (value is! Map) return false;
      var taken = false;
      value.forEach((id, dynamic raw) {
        if (taken || raw is! Map) return;
        if (exceptUid != null && id.toString() == exceptUid) return;
        final row = raw.map((k, dynamic v) => MapEntry(k.toString(), v));
        final stored = normalizeAccountEmail(row['email']?.toString() ?? '');
        if (stored == key) taken = true;
      });
      return taken;
    } catch (_) {
      return false;
    }
  }

  Future<void> touchLastLogin(String uid) async {
    await _users.child(uid).update({
      'lastLoginAt': _isoUtcNow(),
    });
  }

  Future<void> touchPasswordUpdated(String uid) {
    return _users.child(uid).update({
      'hasPassword': true,
      'passwordUpdatedAt': _isoUtcNow(),
    });
  }

  Future<String?> getUserRole(String uid) async {
    final snapshot = await _users.child(uid).child('role').get();
    final value = snapshot.value;
    if (value is String && value.trim().isNotEmpty) {
      return value.trim().toLowerCase();
    }
    return null;
  }

  Future<bool> isBlocked(String uid) async {
    final snapshot = await _users.child(uid).get();
    final value = snapshot.value;
    if (value is Map) {
      final row = value.map((k, dynamic v) => MapEntry(k.toString(), v));
      if (row['blocked'] == true) return true;
      return (row['status'] as String?)?.toLowerCase() == 'blocked';
    }
    return snapshot.child('blocked').value == true;
  }

  Stream<bool> watchBlocked(String uid) {
    return _users.child(uid).onValue.map((event) {
      final value = event.snapshot.value;
      if (value is Map) {
        final row = value.map((k, dynamic v) => MapEntry(k.toString(), v));
        if (row['blocked'] == true) return true;
        return (row['status'] as String?)?.toLowerCase() == 'blocked';
      }
      return false;
    });
  }

  Future<Map<String, dynamic>?> getUserProfile(String uid) async {
    final snapshot = await _users.child(uid).get();
    final value = snapshot.value;
    if (value is Map) {
      return value.map(
        (key, dynamic v) => MapEntry(key.toString(), v),
      );
    }
    return null;
  }

  Future<void> setLowBalanceBaisa(String uid, int baisa) {
    return _users.child(uid).update({
      'lowBalanceBaisa': baisa,
      'updatedAt': _isoUtcNow(),
    });
  }

  Future<void> setNotificationsEnabled(String uid, bool enabled) {
    return _users.child(uid).update({
      'notificationsEnabled': enabled,
      'updatedAt': _isoUtcNow(),
    });
  }

  Future<void> updateProfileBasics({
    required String uid,
    required String displayName,
    required String phoneE164,
    required String countryIso,
    String? photoUrl,
  }) {
    return _users.child(uid).update({
      'displayName': displayName,
      'phoneE164': phoneE164,
      'countryIso': countryIso,
      'photoUrl': photoUrl,
      'updatedAt': _isoUtcNow(),
    });
  }
}
