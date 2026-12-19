import 'package:shared_preferences/shared_preferences.dart';

import 'user_profile_repository.dart';

class AppOnboardingStore {
  AppOnboardingStore._();
  static final AppOnboardingStore instance = AppOnboardingStore._();

  static const _prefix = 'app_onboarding_done_v1_';

  String _key(String uid) => '$_prefix$uid';

  Future<bool> hasCompleted(String uid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_key(uid)) == true;
    } catch (_) {
      return false;
    }
  }

  Future<void> markCompleted(String uid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_key(uid), true);
    } catch (_) {}
  }

  Future<bool> shouldShow(String uid) async {
    if (await hasCompleted(uid)) return false;
    try {
      final profile = await UserProfileRepository().getUserProfile(uid);
      final raw = profile?['createdAt']?.toString();
      final created = DateTime.tryParse(raw ?? '');
      if (created != null) {
        final age = DateTime.now().toUtc().difference(created.toUtc());
        if (age > const Duration(hours: 24)) {
          await markCompleted(uid);
          return false;
        }
      }
    } catch (_) {}
    return true;
  }
}
