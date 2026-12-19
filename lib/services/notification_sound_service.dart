import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'app_settings_controller.dart';
import 'notification_preference_service.dart';

class NotificationSoundService {
  NotificationSoundService._();
  static final NotificationSoundService instance = NotificationSoundService._();

  AudioPlayer? _player;
  bool _configured = false;

  Future<void> _ensurePlayer() async {
    if (_player != null) return;
    try {
      final player = AudioPlayer();
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setVolume(0.55);
      if (!_configured) {
        await AudioPlayer.global.setAudioContext(
          AudioContext(
            android: const AudioContextAndroid(
              isSpeakerphoneOn: false,
              stayAwake: false,
              contentType: AndroidContentType.sonification,
              usageType: AndroidUsageType.notificationEvent,
              audioFocus: AndroidAudioFocus.none,
            ),
            iOS: AudioContextIOS(
              category: AVAudioSessionCategory.ambient,
            ),
          ),
        );
        _configured = true;
      }
      _player = player;
    } catch (e) {
      debugPrint('notification sound init failed: $e');
    }
  }

  Future<void> playIfEnabled() async {
    if (!NotificationPreferenceService.instance.enabled) return;
    if (!AppSettingsController.instance.notificationSoundEnabled) return;
    try {
      await _ensurePlayer();
      final player = _player;
      if (player == null) return;
      await player.stop();
      await player.play(AssetSource('sounds/alert.wav'));
    } catch (e) {
      debugPrint('notification sound play failed: $e');
    }
  }
}
