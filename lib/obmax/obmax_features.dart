// OB Max: which Moonfin features this build shows. Upstream code asks here
// through short `// OBMAX:` hooks instead of growing its own conditions, so a
// rebase only has to keep the hooks in place.

abstract final class ObMaxFeatures {
  /// Animated OB Max splash at cold start (see ObMaxBoot).
  static const splash = true;

  /// Firebase push needs Moonfin's Firebase project, which OB Max is not part of.
  static const pushMessaging = false;

  /// One fixed server: no server list, no "add" or "change server", no
  /// unified multi-server library.
  static const serverSwitching = false;

  /// Jellyfin only: Emby Connect and Emby detection are off.
  static const emby = false;

  /// Plex sign-in (Moonfin 3.0) talks to plex.tv, outside the OB Max server.
  static const plex = false;

  /// Library kinds removed from navigation and libraries.
  static const books = false;
  static const music = false;
  static const liveTv = false;
  static const games = false;

  /// Requests through Seerr, relayed by the Moonbase plugin inside Jellyfin
  /// (/Moonfin/Seerr/...), so it rides on the same mTLS host.
  static const seerr = true;

  /// The receiver or external app fetches the stream itself, without the
  /// client certificate, so these can never work behind mTLS.
  static const cast = false;
  static const externalPlayer = false;

  /// Android plays through Media3 only (the path validated with mTLS).
  static const playbackEngineChoice = false;

  /// Whether the server re-encodes the picture of a Dolby Vision file for a
  /// TV that lacks Dolby Vision or HDR. The OB Max server never transcodes
  /// video, so it would send the same picture back in a stream that can't be
  /// seeked (every seek returns to the start), with the audio re-encoded for
  /// nothing: the file direct plays instead. A Dolby Vision profile no
  /// Android device decodes still goes to the server. Not const only so the
  /// upstream Dolby Vision tests can restore Moonfin's behavior; nothing
  /// else sets it.
  static bool serverConvertsPicture = false;

  /// One OB Max theme, no theme, accent or theme store choice.
  static const themeChoice = false;

  /// The OB Max logo replaces the user's avatar at the top left (it still
  /// opens the user menu).
  static const toolbarLogo = true;

  /// The admin area for Jellyfin admins on Android TV too. Moonfin has no TV
  /// layout for it, so it is usable but not tuned for the remote.
  static const adminOnTv = true;

  /// The player's loading overlay shows the spinning OB Max logo and a French
  /// label (see ObMaxLoadingOverlay).
  static const loadingOverlay = true;

  /// Moonfin's first-run wizard asks for what OB Max fixes.
  static const setupWizard = false;

  /// The trimmed OB Max settings panel (see obmax_settings_panel.dart): only
  /// what the user may change, no settings search.
  static const settingsPanel = true;

  /// Home rows are fixed (see ObMaxDefaults.homeSections).
  static const homeSectionsEditor = false;

  /// Details page sections OB Max leaves out (Moonfin 3.0): a person's
  /// IMDb, TMDB and social media links, and TMDB reviews. Both open sites
  /// outside the OB Max server.
  static const hiddenDetailSections = <String>{'personLinks', 'reviews'};

  /// Collection types (Jellyfin `CollectionType`) hidden everywhere. Music
  /// videos stay: the Concerts library may use that type.
  static const hiddenCollectionTypes = <String>{'books', 'music', 'livetv'};

  /// Routes of the features above. The router sends them home, so a deep
  /// link or a leftover entry point cannot reach them.
  static const _blockedRoutePrefixes = [
    '/music/',
    '/books/',
    '/player/book/',
    '/games/',
    '/game/',
    '/game-player/',
    '/romm-account',
    '/live-tv',
    if (!seerr) '/seerr',
    '/player/external',
    if (!plex) '/plex-sign-in',
  ];

  static bool isRouteBlocked(String path) =>
      _blockedRoutePrefixes.any(path.startsWith);

  static bool isCollectionTypeVisible(String? collectionType) =>
      !hiddenCollectionTypes.contains(collectionType?.toLowerCase());
}
