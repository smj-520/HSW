import 'package:cpp/models/admin_models.dart';
import 'package:cpp/utils/admin_logic.dart';
import 'package:cpp/utils/admin_report_stats.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

UserModel _student({
  required String uid,
  DateTime? createdAt,
  DateTime? lastLoginAt,
}) {
  return UserModel(
    uid: uid,
    name: uid,
    email: '$uid@host.edu.om',
    phone: '',
    role: 'user',
    isBlocked: false,
    createdAt: createdAt,
    lastLoginAt: lastLoginAt,
  );
}

void main() {
  final now = DateTime.utc(2026, 12, 6, 12);

  test('login within 30 days is active, including exactly 30 days', () {
    expect(loggedInWithin30Days(now, now), isTrue);
    expect(
      loggedInWithin30Days(now.subtract(const Duration(days: 30)), now),
      isTrue,
    );
    expect(
      loggedInWithin30Days(now.subtract(const Duration(days: 30, seconds: 1)), now),
      isFalse,
    );
    expect(loggedInWithin30Days(null, now), isFalse);
  });

  test('report active and inactive ignore the selected period', () {
    final clock = DateTime.now().toUtc();
    final recent = _student(
      uid: 'recent',
      lastLoginAt: clock.subtract(const Duration(days: 2)),
    );
    final old = _student(
      uid: 'old',
      lastLoginAt: clock.subtract(const Duration(days: 40)),
    );
    final missing = _student(uid: 'missing');
    final users = [recent, old, missing];
    final week = DateTimeRange(
      start: clock.subtract(const Duration(days: 6)),
      end: clock,
    );

    expect(
      reportActiveUsers(users, week.start, week.end).map((u) => u.uid),
      ['recent'],
    );
    expect(
      reportInactiveUsers(users, week.start, week.end).map((u) => u.uid),
      ['old', 'missing'],
    );
    expect(reportStudentUsers(users), hasLength(3));
  });

  test('new users use registration date inside the selected period', () {
    final inside = _student(uid: 'new', createdAt: DateTime.utc(2026, 12, 4));
    final outside = _student(uid: 'old-reg', createdAt: DateTime.utc(2026, 10, 1));
    final range = DateTimeRange(
      start: DateTime.utc(2026, 12, 1),
      end: DateTime.utc(2026, 12, 6),
    );
    expect(
      reportNewUsers([inside, outside], range.start, range.end).map((u) => u.uid),
      ['new'],
    );
  });
}
