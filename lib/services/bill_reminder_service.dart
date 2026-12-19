import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../core/money.dart';
import '../models/bill_model.dart';
import '../utils/wallet_alerts.dart';
import 'bill_service.dart';
import 'notification_preference_service.dart';

class BillReminderService {
  BillReminderService._();
  static final BillReminderService instance = BillReminderService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _ready = false;
  bool _rescheduleBusy = false;
  bool _rescheduleQueued = false;
  String? _rescheduleUid;

  Future<void> init() async {
    try {
      tzdata.initializeTimeZones();
      try {
        tz.setLocalLocation(tz.getLocation('Asia/Muscat'));
      } catch (_) {}
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      const ios = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      await _plugin.initialize(
        const InitializationSettings(android: android, iOS: ios),
      );
      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.requestNotificationsPermission();
      await androidPlugin?.requestExactAlarmsPermission();
      _ready = true;
    } catch (_) {
      _ready = false;
    }
  }

  int _id(String billId, {required bool dayBefore}) {
    final base = billId.hashCode & 0x3fffffff;
    return dayBefore ? base : base + 1;
  }

  Future<void> cancelForBill(String billId) async {
    if (!_ready) return;
    try {
      await _plugin.cancel(_id(billId, dayBefore: true));
      await _plugin.cancel(_id(billId, dayBefore: false));
    } catch (_) {}
  }

  Future<void> cancelAll() async {
    if (!_ready) return;
    try {
      await _plugin.cancelAll();
    } catch (_) {}
  }

  Future<bool> areSystemNotificationsAllowed() async {
    if (!_ready) return false;
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final androidEnabled = await android?.areNotificationsEnabled();
      if (androidEnabled != null) return androidEnabled;
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      final iosEnabled = await ios?.checkPermissions();
      if (iosEnabled != null) {
        return iosEnabled.isEnabled;
      }
    } catch (_) {}
    return true;
  }

  Future<bool> requestPermissions() async {
    if (!_ready) {
      try {
        await init();
      } catch (_) {}
    }
    var granted = true;
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final androidResult = await android?.requestNotificationsPermission();
      if (androidResult != null) granted = androidResult;
      await android?.requestExactAlarmsPermission();
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      final iosResult = await ios?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      if (iosResult != null) granted = iosResult;
    } catch (_) {}
    return granted && await areSystemNotificationsAllowed();
  }

  Future<void> scheduleForBill(BillModel bill) async {
    if (!_ready || bill.isPaid) return;
    if (!NotificationPreferenceService.instance.enabled) return;
    await cancelForBill(bill.id);
    final amount = Money.format(bill.amountBaisa);
    final due = DateTime(
      bill.dueDate.year,
      bill.dueDate.month,
      bill.dueDate.day,
      9,
    );
    final before = due.subtract(const Duration(days: 1));
    await _schedule(
      id: _id(bill.id, dayBefore: true),
      when: before,
      title: 'Bill due tomorrow',
      body: '${bill.name} ($amount) is due tomorrow.',
    );
    await _schedule(
      id: _id(bill.id, dayBefore: false),
      when: due,
      title: 'Bill due today',
      body: '${bill.name} ($amount) is due today.',
    );
  }

  Future<void> rescheduleUnpaid(String uid) async {
    _rescheduleUid = uid;
    if (_rescheduleBusy) {
      _rescheduleQueued = true;
      return;
    }
    _rescheduleBusy = true;
    try {
      do {
        _rescheduleQueued = false;
        final currentUid = _rescheduleUid ?? uid;
        final allowed =
            await NotificationPreferenceService.instance.isEnabledFor(currentUid);
        if (!allowed) {
          await cancelAll();
          continue;
        }
        try {
          final all = await BillService().loadBillList(currentUid);
          for (final bill in all) {
            if (bill.isPaid) {
              await cancelForBill(bill.id);
            }
          }
          for (final bill in BillService().unpaidBills(all)) {
            await scheduleForBill(bill);
          }
        } catch (_) {}
      } while (_rescheduleQueued);
    } finally {
      _rescheduleBusy = false;
    }
  }

  Future<void> _showOnceToday({
    required int id,
    required String title,
    required String body,
  }) async {
    final now = DateTime.now();
    final key =
        'bill_now_${id}_${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(key) == true) return;
      await showNow(
        id: id,
        title: title,
        body: body,
        channelId: 'bills',
        channelName: 'Bill reminders',
      );
      await prefs.setBool(key, true);
    } catch (_) {}
  }

  Future<void> showNow({
    required int id,
    required String title,
    required String body,
    required String channelId,
    required String channelName,
  }) async {
    if (!_ready) return;
    if (!NotificationPreferenceService.instance.enabled) return;
    try {
      await _plugin.show(
        id,
        title,
        body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelName,
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: const DarwinNotificationDetails(),
        ),
      );
    } catch (_) {}
  }

  Future<void> _schedule({
    required int id,
    required DateTime when,
    required String title,
    required String body,
  }) async {
    if (!_ready) return;
    if (!NotificationPreferenceService.instance.enabled) return;
    final now = DateTime.now();
    if (!shouldScheduleAt(when: when, now: now)) {
      final sameCalendarDay = when.year == now.year &&
          when.month == now.month &&
          when.day == now.day;
      if (sameCalendarDay) {
        await _showOnceToday(id: id, title: title, body: body);
      }
      return;
    }
    try {
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        tz.TZDateTime.from(when, tz.local),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'bills',
            'Bill reminders',
            channelDescription: 'Due-date reminders for hostel bills',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (_) {}
  }
}
