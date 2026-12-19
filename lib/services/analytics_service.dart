import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';

import '../utils/admin_report_stats.dart';

class AnalyticsService {
  AnalyticsService({FirebaseDatabase? database})
      : _events = (database ?? FirebaseDatabase.instance).ref('analytics');

  final DatabaseReference _events;
  String? _lastType;
  DateTime? _lastAt;

  static const login = 'login';
  static const pageHome = 'page_home';
  static const pageBudget = 'page_budget';
  static const pageBills = 'page_bills';
  static const pageTransactions = 'page_transactions';

  Future<void> log(String type) async {
    if (Firebase.apps.isEmpty) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.isEmpty) return;
    final now = DateTime.now();
    if (_lastType == type &&
        _lastAt != null &&
        now.difference(_lastAt!) < const Duration(seconds: 2)) {
      return;
    }
    _lastType = type;
    _lastAt = now;
    try {
      await _events.push().set({
        'uid': uid,
        'type': type,
        'at': now.toUtc().toIso8601String(),
      });
    } catch (_) {}
  }

  Future<List<AnalyticsEvent>> loadEvents() async {
    try {
      final snapshot = await _events.get();
      final value = snapshot.value;
      if (value is! Map) return [];
      final list = <AnalyticsEvent>[];
      value.forEach((_, dynamic raw) {
        if (raw is! Map) return;
        final row = raw.map((k, dynamic v) => MapEntry(k.toString(), v));
        final type = row['type']?.toString() ?? '';
        final uid = row['uid']?.toString() ?? '';
        final at = DateTime.tryParse(row['at']?.toString() ?? '');
        if (type.isEmpty || at == null) return;
        list.add(AnalyticsEvent(type: type, uid: uid, at: at));
      });
      return list;
    } catch (_) {
      return [];
    }
  }
}
