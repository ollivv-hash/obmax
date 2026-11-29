import '../../util/platform_detection.dart';

/// OB Max: which engine plays the videos on Apple platforms.
///
/// From 2.1.0 to 2.3.0 macOS played through mpv (media_kit) by default,
/// because AetherEngine read only 8 to 16 MB ahead and stalled over a remote
/// link. Moonfin 3.1 took libmpv out of the Apple builds (two FFmpeg builds
/// in one binary abort playback), so since 2.3.0 there is no mpv on macOS
/// and building its backend stopped the app at startup, on the splash logo.
/// macOS is back on AetherEngine, as in Moonfin, whose network reader has
/// had many stall fixes since. The old `obmax_macos_mpv_player` setting is
/// ignored.
///
/// The hooks in upstream code still ask here, so bringing mpv back to macOS
/// would only take [useMpv] and the media_kit libs.
abstract final class ObMaxMacPlayer {
  /// mpv plays the videos on this Mac: never, the Apple builds carry no
  /// libmpv.
  static bool get useMpv => false;

  /// AetherEngine plays the videos: iOS and macOS.
  static bool get usesAether =>
      PlatformDetection.isIOS || (PlatformDetection.isMacOS && !useMpv);
}
