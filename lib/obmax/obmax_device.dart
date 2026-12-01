import 'package:flutter/services.dart';

import '../util/platform_detection.dart';

/// OB Max "light box": an Android TV box short on memory (low-RAM flag, 2 GB
/// or less, or a Vivante GPU). Detected once on the Android side
/// (`ObMaxDevice.kt`, which also logs the criteria), read here so Dart
/// settings can follow it. Everything else reads as "not a light box".
abstract final class ObMaxDevice {
  static const _channel = MethodChannel('obmax/device');

  static bool _lightBox = false;
  static bool _loaded = false;

  /// Whether this device gets the light box settings. False until [load]
  /// answers, and everywhere but Android TV.
  static bool get isLightBox => _lightBox;

  /// Whether media bar trailers may play here: never on a light box, where
  /// the trailer decoder is what memory runs out on. The poster stays.
  static bool get allowsTrailers => !_lightBox;

  static Future<void> load() async {
    if (_loaded || !PlatformDetection.isAndroid) return;
    try {
      final info = await _channel.invokeMapMethod<String, dynamic>('info');
      _lightBox = info?['lightBox'] == true;
      _loaded = true;
    } catch (_) {
      // An engine without the activity (audio service) has no channel; the
      // next session ready asks again.
    }
  }
}
