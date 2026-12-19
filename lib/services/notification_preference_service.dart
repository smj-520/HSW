import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'in_app_notification_service.dart';
import 'user_profile_repository.dart';

class NotificationPreferenceService extends ChangeNotifier {
  NotificationPreferenceService._();
  static final NotificationPreferenceService instance =
      NotificationPreferenceService._();

  String? _uid;
  bool _enabled = true;

  bool get enabled => _enabled;
  String? get uid => _uid;

  String _key(String uid) => 'notifications_enabled_$uid';

  Future<void> bind(String uid) async {
    final already = _uid == uid;
    _uid = uid;
    var value = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final local = prefs.getBool(_key(uid));
      if (local != null) {
        value = local;
      } else {
        try {
          final profile = await UserProfileRepository().getUserProfile(uid);
          final raw = profile?['notificationsEnabled'];
          if (raw is bool) value = raw;
        } catch (_) {}
      }
    } catch (_) {}
    if (already && _enabled == value) return;
    _enabled = value;
    notifyListeners();
  }

  Future<bool> isEnabledFor(String uid) async {
    if (_uid == uid) return _enabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_key(uid)) ?? true;
    } catch (_) {
      return true;
    }
  }

  Future<void> setEnabled(bool enabled) async {
    _enabled = enabled;
    notifyListeners();
    final uid = _uid;
    if (uid != null) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(_key(uid), enabled);
      } catch (_) {}
      try {
        await UserProfileRepository().setNotificationsEnabled(uid, enabled);
      } catch (_) {}
    }
    if (!enabled) {
      InAppNotificationService.instance.suppressDelivery();
    }
  }

  @visibleForTesting
  void debugReset() {
    _uid = null;
    _enabled = true;
  }
}
