import 'dart:async';

import 'package:flutter/foundation.dart'; // kIsWeb
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';

/// Vibration feedback for game events.
///
/// This replaces the old SoundService. That class played four effects —
/// correct, wrong, tick and success — but the audio files were never added to
/// assets/sounds, so every call failed into a silent catch and the sound switch
/// in Settings did nothing at all. The game is meant to be silent, so the audio
/// path and the audioplayers dependency are gone. Haptics stayed because they
/// are the half that always worked.
class HapticsService {
  static final HapticsService _instance = HapticsService._internal();
  factory HapticsService() => _instance;
  HapticsService._internal();

  static const _prefsKey = 'haptics_enabled';

  /// Mirrors the Settings switch. Persisted, so turning vibration off actually
  /// sticks — it used to live only in memory and quietly came back on at every
  /// launch, which reads as the switch being broken.
  bool _enabled = true;

  bool get enabled => _enabled;

  set enabled(bool value) {
    if (_enabled == value) return;
    _enabled = value;
    unawaited(_persist(value));
  }

  /// Reads the stored preference. Called once at startup, before any screen can
  /// show the switch.
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _enabled = prefs.getBool(_prefsKey) ?? true;
    } catch (_) {
      // Defaults to on, which is what it was already set to.
    }
  }

  Future<void> _persist(bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefsKey, value);
    } catch (_) {
      // The toggle still works for this session; only the memory of it is lost.
    }
  }

  /// Web has no haptics API, so every call there is a no-op.
  void _fire(void Function() feedback) {
    if (!_enabled || kIsWeb) return;
    feedback();
  }

  void correct() => _fire(HapticFeedback.lightImpact);

  void wrong() => _fire(HapticFeedback.mediumImpact);

  void success() => _fire(HapticFeedback.lightImpact);

  /// For taps on choices and buttons.
  void tap() => _fire(HapticFeedback.selectionClick);
}
