import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:jellyfin_preference/jellyfin_preference.dart';
import 'package:moonfin/data/database/offline_database.dart';
import 'package:moonfin/data/models/aggregated_item.dart';
import 'package:moonfin/data/repositories/offline_repository.dart';
import 'package:moonfin/di/modules/playback_module.dart';
import 'package:moonfin/obmax/obmax_features.dart';
import 'package:moonfin/preference/preference_constants.dart';
import 'package:moonfin/preference/user_preferences.dart';
import 'package:moonfin/ui/screens/detail/item_detail_screen.dart';
import 'package:moonfin/util/platform_detection.dart';
import 'package:playback_core/playback_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

// The OB Max server never re-encodes the picture, so a Dolby Vision file on a
// TV without Dolby Vision or HDR direct plays: the server would send the same
// picture back in a stream every seek takes back to the start.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late OfflineDatabase db;
  late UserPreferences prefs;

  // A WEB-DL Dolby Vision 8.1 episode: HEVC with an HDR10 base layer.
  const profile81 = <String, dynamic>{
    'Type': 'Video',
    'Codec': 'hevc',
    'VideoRangeType': 'DOVIWithHDR10',
    'DvProfile': 8,
    'DvBlSignalCompatibilityId': 1,
  };

  StreamResolutionResult resolution(Map<String, dynamic> video) =>
      StreamResolutionResult(
        streamUrl: 'http://server/stream.mkv',
        mediaSourceId: 'source-1',
        playMethod: StreamPlayMethod.directPlay,
        container: 'mkv',
        videoRangeType: video['VideoRangeType'] as String?,
        mediaStreams: [video],
      );

  AggregatedItem episode() => AggregatedItem(
    id: 'episode-dv',
    serverId: 'http://server',
    rawData: const {
      'Id': 'episode-dv',
      'Type': 'Episode',
      'Name': 'DV Episode',
      'MediaSources': [
        {
          'Id': 'source-1',
          'MediaStreams': [profile81],
        },
      ],
    },
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues(const {});
    final store = PreferenceStore();
    await store.init();
    prefs = UserPreferences(store);
    db = OfflineDatabase(DatabaseConnection(NativeDatabase.memory()));
    GetIt.instance
      ..registerSingleton<UserPreferences>(prefs)
      ..registerSingleton<OfflineRepository>(OfflineRepository(db));
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    PlatformDetection.setTvMode(true);
  });

  tearDown(() async {
    await GetIt.instance.reset();
    await db.close();
    debugDefaultTargetPlatformOverride = null;
    PlatformDetection.setTvMode(false);
    PlatformDetection.setDisplayHdrTypes(null);
    PlatformDetection.setMediaCodecCapabilities(null);
  });

  test('the server does not convert the picture', () {
    expect(ObMaxFeatures.serverConvertsPicture, isFalse);
  });

  test('a TV without HDR direct plays Dolby Vision', () {
    PlatformDetection.setDisplayHdrTypes(const <String>[]);
    expect(dolbyVisionTranscodeReason(resolution(profile81), prefs), isNull);
  });

  test('a remembered "transcode" answer no longer applies', () async {
    PlatformDetection.setDisplayHdrTypes(const <String>['HDR10']);
    await prefs.set(
      UserPreferences.dolbyVisionFallbackBehavior,
      DolbyVisionFallbackBehavior.transcode,
    );
    expect(dolbyVisionTranscodeReason(resolution(profile81), prefs), isNull);
  });

  test('a profile no Android device decodes still goes to the server', () {
    PlatformDetection.setDisplayHdrTypes(const <String>['DOLBY_VISION']);
    PlatformDetection.setMediaCodecCapabilities(const <String, dynamic>{
      'supportsDvP7': true,
    });
    const profile5 = <String, dynamic>{
      'Type': 'Video',
      'Codec': 'hevc',
      'VideoRangeType': 'DOVI',
    };
    expect(
      dolbyVisionTranscodeReason(resolution(profile5), prefs),
      'dolbyVisionProfileNotDirectPlayable',
    );
  });

  testWidgets('no Dolby Vision question before playing', (tester) async {
    PlatformDetection.setDisplayHdrTypes(const <String>['HDR10']);
    await tester.pumpWidget(const MaterialApp(home: Scaffold()));
    final context = tester.element(find.byType(Scaffold));
    final force = await shouldForceTranscodeForDolbyVisionQueue(context, [
      episode(),
    ]);
    expect(force, isFalse);
    expect(find.byType(Dialog), findsNothing);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('a TV without HDR plays the episode without the server', (
    tester,
  ) async {
    PlatformDetection.setDisplayHdrTypes(const <String>[]);
    await tester.pumpWidget(const MaterialApp(home: Scaffold()));
    final context = tester.element(find.byType(Scaffold));
    final force = await shouldForceTranscodeForDolbyVisionQueue(context, [
      episode(),
    ]);
    expect(force, isFalse);
    debugDefaultTargetPlatformOverride = null;
  });
}
