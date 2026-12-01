import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:jellyfin_preference/jellyfin_preference.dart';
import 'package:server_core/server_core.dart';

import '../auth/repositories/session_repository.dart';
import '../preference/home_section_config.dart';
import '../preference/preference_constants.dart';
import '../preference/user_preferences.dart';
import '../util/game_library.dart';
import '../util/platform_detection.dart';
import 'obmax_device.dart';
import 'obmax_features.dart';

/// OB Max forces the language to French, English only standing behind it for
/// a missing string.
const kObMaxLocale = Locale('fr');

/// Settings OB Max fixes rather than lets the user pick. Most are per account
/// in Moonfin, so they are written again each time a session becomes ready,
/// and their tiles are hidden (see ObMaxFeatures).
abstract final class ObMaxDefaults {
  static StreamSubscription<SessionState>? _sessionSub;

  /// Applies the defaults now and after every login or account switch, and
  /// installs the library filter. Called once from `main()` after DI.
  static Future<void> install() async {
    userViewsFilter = filterUserViews;
    await apply();
    _sessionSub ??= GetIt.instance<SessionRepository>().stateStream
        .where((s) => s == SessionState.ready)
        .listen((_) => unawaited(apply()));
  }

  static Future<void> apply() async {
    await ObMaxDevice.load();
    final prefs = GetIt.instance<UserPreferences>();
    Future<void> force<T>(Preference<T> pref, T value) async {
      if (prefs.get(pref) != value) await prefs.set(pref, value);
    }

    // One OB Max theme, gold TV focus.
    await force(UserPreferences.visualTheme, VisualThemeId.moonfin);
    await force(UserPreferences.customThemeId, '');
    await force(UserPreferences.oledMode, OledMode.off);
    await force(UserPreferences.focusColor, AppTheme.obMaxGold);

    // Moonfin's moon logo as the loading animation would undo the branding.
    await force(
      UserPreferences.loadingAnimationImage,
      LoadingAnimationImage.spinner,
    );

    // Navigation buttons of the features OB Max leaves out.
    await force(UserPreferences.showLiveTvButton, false);
    await force(UserPreferences.showSeerrButton, ObMaxFeatures.seerr);
    await force(UserPreferences.showFriendsButton, false);

    // One server, played in-app only.
    await force(UserPreferences.enableMultiServerLibraries, false);
    await force(UserPreferences.useExternalPlayer, false);
    if (PlatformDetection.isAndroid) {
      await force(
        UserPreferences.playbackEnginePreference,
        PlaybackEnginePreference.media3,
      );
    }

    // Home: full-screen media bar with trailers, fixed rows. The trailer
    // setting is synced per account across devices, so a light box does not
    // write it: ObMaxDevice.allowsTrailers holds its trailers back instead.
    await force(UserPreferences.mediaBarEnabled, true);
    await force(
      UserPreferences.mediaBarMode,
      UserPreferences.mediaBarModeMoonfin,
    );
    await force(UserPreferences.mediaBarTrailerPreview, true);
    await force(UserPreferences.mergeContinueWatchingNextUp, false);
    await force(UserPreferences.mergeRecentRowsByType, false);
    await force(
      UserPreferences.homeSectionsJson,
      HomeSectionConfig.toJsonString(homeSections()),
    );
  }

  /// My Media, Continue watching, Next up, the latest additions of each
  /// library (Films, Séries, Concerts in the server's library order), then a
  /// few outside charts served by Moonbase. Everything else is off.
  ///
  /// Home skips a chart the server cannot fill (no Moonbase, no MDBList or
  /// TMDB key there), so these cost nothing on a server without them.
  static List<HomeSectionConfig> homeSections() {
    const shown = [
      HomeSectionType.libraryButtons,
      HomeSectionType.resume,
      HomeSectionType.nextUp,
      HomeSectionType.latestMedia,
      HomeSectionType.justwatchTopMovies,
      HomeSectionType.justwatchTopShows,
      HomeSectionType.mdblistAnticipatedMovies,
      HomeSectionType.tmdbNewDigitalMovies,
    ];
    final rest = HomeSectionConfig.defaults()
        .where((c) => c.isBuiltin && !shown.contains(c.type))
        .toList();
    return [
      for (var i = 0; i < shown.length; i++)
        HomeSectionConfig(type: shown[i], enabled: true, order: i),
      for (var i = 0; i < rest.length; i++)
        rest[i].copyWith(enabled: false, order: shown.length + i),
    ];
  }

  /// French titles of the outside chart rows, which Moonfin writes in
  /// English in `externalCharts`.
  static const _chartTitles = {
    HomeSectionType.mdblistMostWatchedWeekMovies:
        'Films les plus vus cette semaine',
    HomeSectionType.mdblistMostWatchedWeekShows:
        'Séries les plus vues cette semaine',
    HomeSectionType.mdblistMostWatchedYearMovies:
        "Films les plus vus de l'année",
    HomeSectionType.mdblistMostWatchedYearShows:
        "Séries les plus vues de l'année",
    HomeSectionType.mdblistAnticipatedMovies: 'Films les plus attendus',
    HomeSectionType.mdblistAnticipatedShows: 'Séries les plus attendues',
    HomeSectionType.mdblistStreamingChartsMovies: 'Films en tête du streaming',
    HomeSectionType.mdblistStreamingChartsShows: 'Séries en tête du streaming',
    HomeSectionType.justwatchTopMovies: 'Top films en streaming du jour',
    HomeSectionType.justwatchTopShows: 'Top séries en streaming du jour',
    HomeSectionType.tmdbTrendingAllDaily: 'Tendances du jour',
    HomeSectionType.tmdbKoreanDramas: 'Dramas coréens',
    HomeSectionType.tmdbAnime: 'Animes populaires',
    HomeSectionType.tmdbNewDigitalMovies: 'Nouveautés en numérique',
    HomeSectionType.tmdbHiddenGems: 'Pépites méconnues',
    HomeSectionType.tmdbNetflix: 'Populaire sur Netflix',
    HomeSectionType.tmdbPrimeVideo: 'Populaire sur Prime Video',
    HomeSectionType.tmdbDisneyPlus: 'Populaire sur Disney+',
    HomeSectionType.tmdbHboMax: 'Populaire sur HBO Max',
    HomeSectionType.tmdbAppleTv: 'Populaire sur Apple TV',
    HomeSectionType.tmdbParamountPlus: 'Populaire sur Paramount+',
  };

  /// The title Home shows for the outside chart row [section].
  static String chartTitle(HomeSectionType section, String fallback) =>
      _chartTitles[section] ?? fallback;

  static bool _isOffered(Map item) {
    final type = item['CollectionType'] as String?;
    if (!ObMaxFeatures.isCollectionTypeVisible(type)) return false;
    if (ObMaxFeatures.games) return true;
    return !isGameLibrary(
      item['Id']?.toString() ?? '',
      type,
      item['Name'] as String?,
    );
  }

  /// Drops the libraries OB Max does not offer (books, music, live TV) from
  /// every `/UserViews` answer, so they vanish from navigation, My Media,
  /// home rows and pickers alike.
  static Map<String, dynamic> filterUserViews(Map<String, dynamic> response) {
    final items = response['Items'];
    if (items is! List) return response;
    return {
      ...response,
      'Items': [
        for (final item in items)
          if (item is! Map || _isOffered(item)) item,
      ],
    };
  }
}
