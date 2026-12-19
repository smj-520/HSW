import 'dart:collection';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_notification.dart';
import '../utils/in_app_alert_builder.dart';
import 'notification_preference_service.dart';
import 'notification_sound_service.dart';

class InAppNotificationService extends ChangeNotifier {
  InAppNotificationService._();
  static final InAppNotificationService instance = InAppNotificationService._();

  static const _maxItems = 100;

  String? _uid;
  List<AppNotification> _items = [];
  final Queue<AppNotification> _bannerQueue = Queue<AppNotification>();
  AppNotification? _activeBanner;
  bool _loaded = false;

  List<AppNotification> get items => List.unmodifiable(_items);
  int get unreadCount => _items.where((n) => !n.read).length;
  AppNotification? get activeBanner => _activeBanner;

  String _storeKey(String uid) => 'in_app_inbox_$uid';

  Future<void> bind(String uid) async {
    if (_uid == uid && _loaded) return;
    _uid = uid;
    _loaded = false;
    _bannerQueue.clear();
    _activeBanner = null;
    await _load();
  }

  void unbind() {
    _uid = null;
    _loaded = false;
    _items = [];
    _bannerQueue.clear();
    _activeBanner = null;
    notifyListeners();
  }

  @visibleForTesting
  void debugReset() {
    unbind();
  }

  Future<void> _load() async {
    final uid = _uid;
    if (uid == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storeKey(uid));
      if (raw == null || raw.isEmpty) {
        _items = [];
      } else {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          _items = decoded
              .whereType<Map>()
              .map((e) => AppNotification.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        } else {
          _items = [];
        }
      }
    } catch (_) {
      _items = [];
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> _save() async {
    final uid = _uid;
    if (uid == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final trimmed = _items.take(_maxItems).toList();
      _items = trimmed;
      await prefs.setString(
        _storeKey(uid),
        jsonEncode(trimmed.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }

  void suppressDelivery() {
    if (_bannerQueue.isEmpty && _activeBanner == null) return;
    _bannerQueue.clear();
    _activeBanner = null;
    notifyListeners();
  }

  Future<int> ingest(List<InAppAlertDraft> drafts, {DateTime? now}) async {
    if (drafts.isEmpty) return 0;
    if (!NotificationPreferenceService.instance.enabled) return 0;
    if (!_loaded) await _load();
    final origin = now ?? DateTime.now();
    final existing = {for (final item in _items) item.eventKey};
    var added = 0;
    for (final draft in drafts) {
      if (existing.contains(draft.eventKey)) continue;
      existing.add(draft.eventKey);
      final item = AppNotification(
        id: '${draft.eventKey}_${origin.millisecondsSinceEpoch}_$added',
        eventKey: draft.eventKey,
        type: draft.type,
        titleEn: draft.titleEn,
        titleAr: draft.titleAr,
        messageEn: draft.messageEn,
        messageAr: draft.messageAr,
        createdAt: origin,
      );
      _items.insert(0, item);
      _bannerQueue.add(item);
      added++;
    }
    if (added == 0) return 0;
    await _save();
    notifyListeners();
    return added;
  }

  Future<void> markAllRead() async {
    if (_items.every((n) => n.read)) return;
    _items = _items.map((n) => n.copyWith(read: true)).toList();
    await _save();
    notifyListeners();
  }

  Future<void> markRead(String id) async {
    final index = _items.indexWhere((n) => n.id == id);
    if (index < 0 || _items[index].read) return;
    _items[index] = _items[index].copyWith(read: true);
    await _save();
    notifyListeners();
  }

  void showNextBannerIfIdle() {
    if (!NotificationPreferenceService.instance.enabled) {
      suppressDelivery();
      return;
    }
    if (_activeBanner != null || _bannerQueue.isEmpty) return;
    _activeBanner = _bannerQueue.removeFirst();
    notifyListeners();
    NotificationSoundService.instance.playIfEnabled();
  }

  void dismissActiveBanner() {
    if (_activeBanner == null && _bannerQueue.isEmpty) return;
    _activeBanner = null;
    notifyListeners();
  }
}
