import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonfin/obmax/playback/obmax_mac_player.dart';

// Moonfin 3.1 ships no libmpv in the Apple builds: picking mpv on macOS
// built a backend with no library behind it and stopped OB Max 2.3.0 on the
// splash logo.
void main() {
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('macOS plays through AetherEngine, never mpv', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    expect(ObMaxMacPlayer.useMpv, isFalse);
    expect(ObMaxMacPlayer.usesAether, isTrue);
  });

  test('Windows and Android keep mpv and Media3', () {
    for (final platform in [TargetPlatform.windows, TargetPlatform.android]) {
      debugDefaultTargetPlatformOverride = platform;
      expect(ObMaxMacPlayer.usesAether, isFalse, reason: '$platform');
    }
  });
}
