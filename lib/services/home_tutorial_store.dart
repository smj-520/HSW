import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';

import '../utils/home_tutorial_logic.dart';

class HomeTutorialStore {
  HomeTutorialStore({FirebaseDatabase? database})
      : _db = database;

  static final HomeTutorialStore instance = HomeTutorialStore();

  final FirebaseDatabase? _db;

  DatabaseReference? _users() {
    if (Firebase.apps.isEmpty && _db == null) return null;
    return (_db ?? FirebaseDatabase.instance).ref('users');
  }

  Future<bool> shouldShow(String uid) async {
    final users = _users();
    if (users == null) return false;
    try {
      final snapshot = await users.child(uid).get();
      final value = snapshot.value;
      if (value is! Map) return false;
      final row = value.map((key, dynamic v) => MapEntry(key.toString(), v));
      final tutorial = row['homeTutorial'];
      String? status;
      if (tutorial is Map) {
        status = tutorial['status']?.toString();
      }
      final created = DateTime.tryParse(row['createdAt']?.toString() ?? '');
      return homeTutorialShouldShow(
        status: status,
        createdAt: created,
        now: DateTime.now(),
      );
    } catch (_) {
      return false;
    }
  }

  Future<void> markFinished(String uid, {required bool skipped}) async {
    final users = _users();
    if (users == null) return;
    try {
      await users.child(uid).child('homeTutorial').set({
        'done': true,
        'status': skipped
            ? HomeTutorialStatus.skipped
            : HomeTutorialStatus.completed,
        'at': DateTime.now().toUtc().toIso8601String(),
      });
    } catch (_) {}
  }
}
