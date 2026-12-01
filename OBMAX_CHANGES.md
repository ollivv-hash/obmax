# OB Max — suivre Moonfin

Liste des fichiers **upstream** modifiés par OB Max, avec la raison. Tout ce qui est propre à OB Max vit dans `lib/obmax/`, `tools/`, les `res/` des flavors Android et les fichiers `OBMAX_*.md` : ces fichiers ne sont pas listés ici, ils ne peuvent pas entrer en conflit.

Chaque modification dans le code upstream est un point d'accroche court, marqué `// OBMAX:` (ou `# OBMAX:`). Après une synchronisation, `git grep -n OBMAX` doit retrouver toutes les lignes de ce tableau.

## Procédure de synchronisation (merge)

OB Max suit les **versions stables** de Moonfin (tags), par un **merge** sur une branche dédiée : les conflits se règlent une seule fois, l'historique d'`obmax/main` n'est jamais réécrit (pas de force-push), et la branche s'y fusionne en avance rapide après la recette. Le rebase a été abandonné à la synchronisation 3.0.0 (rapport : `docs/obmax/SYNC_REPORT_3.0.0.md`).

```powershell
git fetch upstream --tags
git tag -a backup/<version-obmax>-pre-sync -m "avant synchronisation"; git push origin refs/tags/backup/<version-obmax>-pre-sync
git switch -c sync/upstream-<tag> obmax/main
git merge --no-ff --no-commit <tag>
# lib/l10n/app_localizations*.dart : prendre la version upstream, puis régénérer
# (ils sont produits par `flutter gen-l10n` depuis les .arb).
git checkout --theirs lib/l10n/app_localizations*.dart
# .arb : partir du texte upstream et y réappliquer nos changements clé par clé
# (« Moonfin » → « OB Max »), plutôt que de fusionner les lignes à la main.
. .\tools\obmax_env.ps1; & $script:Flutter gen-l10n
```

Ensuite : traduire en français les nouvelles clés, chercher les nouveaux « Moonfin » visibles, classer les nouveautés visibles (garder, masquer via `ObMaxFeatures`, ou faire arbitrer) et tenir le rapport `docs/obmax/SYNC_REPORT_<tag>.md`.

## Fichiers upstream modifiés

| Fichier | Raison |
|---|---|
| `.gitignore` | Certificats, clés, keystores et `key.properties` jamais dans git ; sorties de `tools/release.ps1` (`/dist/`). |
| `android/app/build.gradle.kts` | `applicationId` privé, lu dans `android/obmax.properties` (écrit par `tools/obmax_private.ps1`, ignoré par git), et nom « OB Max » ; depuis Moonfin 3.1, un seul flavor (`mobile`) sert téléphones et TV ; plugin `google-services` désactivé (push Firebase coupé). |
| `android/app/build.gradle.kts` (ABI) | `abiFilters` réduits à `arm64-v8a` et `armeabi-v7a`, les ABI pour lesquelles `tools/release.ps1` compile Flutter (`--target-platform android-arm,android-arm64`) : un dossier `lib/x86_64` venu d'un plugin ferait planter un appareil x86_64 faute de `libflutter.so`. `android/gradle.properties` : `disable-abi-filtering=true`, sinon le plugin Flutter remet arm, arm64 et x86_64 dans `defaultConfig`, qui s'ajoutent aux filtres des flavors. Moonfin 3.1 ajoute `x86_64` à sa liste `abis` : OB Max la garde en ARM seul. |
| `android/app/build.gradle.kts` (bis) | `storeFile=` dans `keystore.properties` peut désigner un keystore hors du dépôt. |
| `pubspec.yaml` | Version OB Max `1.0.0+1` (et `android_tv_version` / `android_tv_build_number`, lus par Gradle pour la flavor TV). Mise à jour par `tools/release.ps1`. |
| `lib/di/injection.dart` | Nom de client envoyé à Jellyfin (`X-Emby-Authorization`) = « OB Max ». |
| `packages/server_core/lib/src/network/server_user_agent.dart` | User-agent `OBMax/<version>` dans les logs serveur. |
| `lib/data/services/push_messaging_service.dart` | Push Firebase désactivé (`ObMaxFeatures.pushMessaging`) : depuis Moonfin 3.1, Firebase ne démarre qu'à l'enregistrement, donc le garde est en tête de `registerWithCurrentToken()` et de `unregister()`. |
| `lib/data/services/certificate_upload_server.dart` | Page d'envoi du `.p12` depuis le téléphone : version OB Max en français. |
| `lib/l10n/app_fr.arb`, `app_en.arb`, `app_en_GB.arb` | « Moonfin » → « OB Max » dans les textes visibles (sauf URL et chemins `Téléchargements/Moonfin`, qui désignent un vrai dossier). `app_fr.arb` : traductions françaises des clés que Moonfin n'a pas encore traduites (272 à la synchronisation 3.0.0). |
| `lib/l10n/app_localizations*.dart` | Générés depuis les `.arb`. Ne jamais les fusionner à la main : régénérer. |
| `lib/main.dart` | `ObMaxBoot.showSplash()` juste après l'init du binding, et `ObMaxBoot.finish(app)` à la place du `runApp` final : le splash animé tourne pendant toute l'initialisation. |
| `lib/ui/screens/auth/startup_screen.dart` | Affiche la dernière image du splash pendant la restauration de session ; sans certificat valide (supprimé, expiré), va directement à la porte OB Max ; passe toujours par la porte OB Max (jamais par l'écran utilisateurs d'un serveur mémorisé). |
| `lib/ui/navigation/app_router.dart` | La route `serverSelect` ouvre `ObMaxOnboardingScreen` (certificat → test → serveur) : tous les flux upstream qui renvoient vers la sélection de serveur (reconnexion, session expirée, PIN oublié) arrivent sur la porte OB Max. Route Emby Connect redirigée. |
| `lib/ui/screens/auth/server_screen.dart` | Bouton « Sélectionner un serveur » masqué, en TV (pilule) comme sur téléphone (bouton texte). |
| `pubspec.yaml` (assets) | Déclare `assets/obmax/` et `assets/obmax/splash/`. |
| `packages/design/lib/src/theme/theme_registry.dart` | `ThemeRegistry.forcedTheme` : toute résolution de thème renvoie le thème OB Max (installé par `ObMaxTheme.install()`). |
| `lib/app.dart` | `ObMaxTheme.adapt()` autour du `ThemeData` (secondaire, tertiaire, textes secondaires, progression bleue…) ; `_resolveLocale()` renvoie toujours `fr`. |
| `lib/preference/preference_constants.dart` | Valeur `AppTheme.obMaxGold` ajoutée en fin d'enum (couleur du focus TV). |
| `lib/main.dart` | `ObMaxDefaults.install()` après `configureDependencies()` : préférences forcées (thème, focus or, Media3, media bar bandes-annonces, sections d'accueil, pas de multi-serveur ni de lecteur externe), réappliquées à chaque session prête. |
| `packages/server_core/lib/src/api/user_views_api.dart`, `packages/server_jellyfin/lib/src/api/jellyfin_user_views_api.dart` | Filtre global `userViewsFilter` appliqué à chaque réponse `/UserViews` : OB Max y retire les bibliothèques Livres, Musique et Live TV, qui disparaissent partout (navigation, Mes médias, rangées, sélecteurs). |
| `lib/ui/widgets/top_toolbar.dart` | Logo OB Max à la place de l'avatar en haut à gauche (il ouvre toujours le menu utilisateur) ; focus doré sur TV. |
| `lib/ui/screens/home/home_backdrop.dart`, `lib/ui/screens/detail/item_detail_screen.dart` | Voile dégradé `#080A23` 70 % → transparent sur les fonds flous (`ObMaxBackdropVeil`). Sur l'accueil, il enveloppe le `FullscreenBackdropSwitcher`, avant les styles « Coin » et « Haut » ; Moonfin 3.1 a sorti ce fond de `home_screen.dart` vers `home_backdrop.dart`. |
| `lib/ui/navigation/app_router.dart` (bis) | Garde de routes `ObMaxFeatures.isRouteBlocked` (musique, livres, jeux et compte RomM, Live TV, connexion Plex, lecteur externe → accueil, liens profonds compris) ; assistant de premier lancement désactivé. |
| `lib/di/modules/app_module.dart` | Fournisseurs Google Cast, AirPlay et DLNA non enregistrés (incompatibles mTLS). « Lire sur » une autre session Jellyfin reste possible. |
| `lib/ui/screens/detail/detail_buttons.dart`, `lib/ui/screens/detail/item_detail_screen.dart`, `lib/ui/screens/playback/osd_buttons.dart`, `lib/ui/screens/playback/video_player_screen.dart` | Boutons Cast masqués (fiche et lecteur). |
| `lib/playback/mpv_client_certificate.dart` | Bug n°3 du spike : `tls-verify=yes` + `tls-ca-file` (`lib/obmax/playback/mpv_ca_bundle.dart`) quand un certificat client est présenté. Le fichier d'autorités vient du système (Android, magasin Windows via crypt32, trousseau macOS, bundle Linux), complété par `assets/obmax/tls-roots.pem` (ISRG X1/X2, USERTrust). Sans lui, l'OpenSSL de libmpv sur Windows refuse le serveur (`0A000086`) et aucun film ne se lance. |
| `lib/ui/navigation/app_router.dart`, `lib/ui/screens/settings/settings_side_panel.dart` (admin) | Administration ouverte aux admins sur Android TV aussi (`ObMaxFeatures.adminOnTv`, placé devant `adminServerSupported()` depuis Moonfin 3.0) ; Moonfin n'a pas de mise en page TV pour ces écrans. |
| `lib/ui/screens/settings/settings_side_panel.dart` (V2) | Import de `obmax_enrollment.dart`, utilisé par l'écran « Certificat » du panneau OB Max (code d'invitation, renouvellement). |
| `lib/ui/screens/settings/settings_side_panel.dart` | `part` du panneau OB Max (`lib/obmax/settings/obmax_settings_panel.dart`) : depuis Moonfin 3.1, `_buildCategories()` renvoie `_obMaxCategories()` (onglets OB Max, aperçu en direct coupé) à la place des catégories Moonfin ; recherche des réglages masquée (elle atteignait les réglages cachés). Le panneau OB Max reprend une sélection des tuiles Moonfin, dont *Personnalisation > Affichage* (2.1.0 : taille des visuels, rangées de l'accueil, taille de l'interface, animations). |
| `lib/ui/widgets/user_menu_dialog.dart` | Plus de « Sélectionner un serveur » ni de « Déconnecter tous les utilisateurs » (qui supprimait le serveur, et avec lui le certificat), dans la liste d'actions refaite par Moonfin 3.1. |
| `lib/auth/store/client_certificate_store_io.dart`, `lib/auth/store/credential_store_io.dart` | `AndroidOptions(resetOnError: false)` : par défaut, `flutter_secure_storage` efface l'entrée illisible, ou **tout** le stockage après un `readAll` raté, certificat mTLS compris. Une lecture ratée ne renvoie plus rien, sans rien effacer. Les deux stores partagent le même fichier : le réglage doit être sur les deux. |
| `lib/ui/screens/home/home_view_model.dart` | Titres français des lignes externes (MDBList, JustWatch, TMDB), écrits en anglais par Moonfin dans `externalCharts` : `ObMaxDefaults.chartTitle()`. |
| `lib/di/modules/playback_module.dart`, `lib/ui/screens/detail/item_detail_screen.dart`, `test/playback/dolby_vision_transcode_reason_test.dart`, `test/ui/screens/detail/dolby_vision_transcode_gate_test.dart`, `test/ui/screens/detail/dolby_vision_hdr10_base_layer_test.dart` | 2.3.2 : un fichier Dolby Vision sur une TV sans Dolby Vision ni HDR est lu en direct (`ObMaxFeatures.serverConvertsPicture`, à `false`). Moonfin le faisait convertir par le serveur ; le serveur OB Max ne transcode jamais la vidéo, il renvoyait la même image dans un MKV en cours d'écriture, sans index : chaque saut repartait au début, et le son était réencodé pour rien. Plus de question « Dolby Vision » non plus. Un profil Dolby Vision qu'aucun Android ne décode passe toujours par le serveur. Les trois tests Moonfin remettent le drapeau à `true`. |
| `lib/playback/remote_media_notification_service.dart` | Titre de secours « OB Max » au lieu de « Moonfin » dans la notification de lecture à distance (Moonfin 3.1). |
| `lib/ui/widgets/playback/player_loading_overlay.dart` | Chargement de la lecture : logo OB Max qui tourne sur lui-même avec un halo doré, et libellé en français (« Chargement… ») au lieu du texte anglais en dégradé Moonfin (`ObMaxLoadingOverlay`). |
| `android/app/src/main/kotlin/org/moonfin/androidtv/MainActivity.kt` | Enregistre `ObMaxInstaller` (canal `obmax/installer`) pour l'OTA. |
| `android/app/src/main/AndroidManifest.xml` | Permission `REQUEST_INSTALL_PACKAGES` (OTA). |
| `assets/images/logo_and_text.png` | Remplacé par le logo OB Max (même format 1179×266) : il est affiché par les écrans de connexion, l'économiseur d'écran et l'À propos upstream. En cas de conflit au rebase, garder la version OB Max. |
| `ios/Runner/Assets.xcassets/AppIcon.appiconset/*.png` | Icône OB Max (générée depuis `obmax_ipad_1024.png`, sans canal alpha). |
| `macos/Runner/Configs/AppInfo.xcconfig` | App Mac « OB Max », copyright ; l'identifiant vient de `ObMaxPrivate.xcconfig` (privé, ignoré par git). |
| `macos/Runner/Assets.xcassets/AppIcon.appiconset/*.png` | Icône OB Max au gabarit macOS (carré arrondi avec ombre, généré depuis l'icône iOS). |
| `build-macos.sh` | `APP_NAME="OB Max"` (nom du `.app` et du `.dmg`). |
| `windows/runner/Runner.rc`, `windows/runner/main.cpp` | App Windows « OB Max » (ressource de version, titre de fenêtre). L'exécutable garde le nom `moonfin.exe`. |
| `windows/runner/resources/app_icon.ico` | Icône OB Max (carré arrondi, 16 à 256 px). |
| `build-windows.ps1` | Installateur OB Max : nom, éditeur, dossier `OB Max`, `AppId` propre (n'écrase ni ne désinstalle jamais Moonfin), assistant en français, fichier `obmax-windows-<version>.exe`. |
| `lib/di/modules/playback_module.dart`, `lib/ui/screens/playback/video_player_screen.dart`, `lib/ui/widgets/video_mini_player.dart`, `lib/playback/media_kit_player_backend.dart` | Moteur de lecture sur Mac (`ObMaxMacPlayer`, `lib/obmax/playback/obmax_mac_player.dart`) : `ObMaxMacPlayer.usesAether` remplace `isIOS || isMacOS` dans le choix du backend et de la surface vidéo (le lecteur Apple natif de Moonfin 3.0 reste réservé à iOS et tvOS). De 2.1.0 à 2.3.0, macOS lisait avec mpv par défaut (réglage « Lire avec mpv »), AetherEngine se coupant à distance sur un film à fort débit. Moonfin 3.1 a retiré libmpv des builds Apple (deux FFmpeg dans un binaire font échouer la lecture) : en 2.3.0, construire le backend mpv bloquait l'app sur le logo au démarrage. Depuis 2.3.3, `useMpv` vaut toujours `false`, le réglage est retiré et macOS lit avec AetherEngine comme dans Moonfin ; les points d'accroche restent pour un éventuel retour de mpv. |
| `lib/ui/screens/settings/settings_side_panel.dart` (lecteur) | Import de `obmax_mac_player.dart` pour l'interrupteur du panneau OB Max. |
| `lib/preference/detail_section_layout.dart` | Sections de fiche masquées (`ObMaxFeatures.hiddenDetailSections` : liens des personnes, critiques TMDB, ajoutées par Moonfin 3.0) dans `DetailSection.isOffered` et `DetailSectionVisibility.shows`. |
| `lib/data/services/app_update_service.dart` | Le vérificateur de mises à jour desktop (DMG) lit les releases OB Max (`kObMaxReleasesRepo`) au lieu de celles de Moonfin. |
| `pubspec.yaml` (son du splash, 2.2) | Dépendance `audioplayers` (MIT) pour le jingle du splash (`lib/obmax/splash/obmax_splash_sound.dart`). `dependency_overrides` : `audioplayers_linux` → `packages/audioplayers_linux_disabled`, plugin Dart vide qui évite GStreamer au build Linux (pas de son sur Linux). Android : du Kotlin seulement, aucun `.so`, donc le contrôle ABI de `release.ps1` n'est pas touché. `pubspec.lock` suit. |
| `lib/l10n/app_en.arb`, `app_fr.arb` (son du splash) | Clés `obmaxSplashSoundSetting` et `obmaxSplashSoundSettingSubtitle` (« Son au démarrage »). Les `app_localizations*.dart` sont régénérés. |
| `lib/ui/screens/settings/settings_side_panel.dart` (son du splash) | Import de `obmax_splash_sound.dart` pour l'interrupteur « Son au démarrage » de *Personnalisation*. |
| `android/app/src/main/kotlin/org/moonfin/androidtv/MainActivity.kt` (box légère) | Enregistre `ObMaxDevice` (canal `obmax/device`) : détection « box légère » (TV + low-RAM, ≤ 2 Go ou GPU Vivante), journalisée une fois ; sur GPU Vivante, remet à l'endroit les `FlutterImageView` de la composition hybride (interface retournée haut-bas pendant la lecture sur la Bouygtel4K). |
| `packages/moonfin_native_video/android/src/main/kotlin/org/moonfin/nativevideo/Media3VideoView.kt` | Box légère : `LoadControl` d'`ObMaxLightBox` (24 Mo, 15 à 30 s, octets prioritaires), et trace mémoire (création du lecteur, décodeur, première image, +30 s). Sans effet ailleurs (`ObMaxLightBox.enabled=false`). |
| `lib/preference/user_preferences.dart` | `resolveMediaBarTrailerPreview()` : pas de bande-annonce sur box légère (`ObMaxDevice.allowsTrailers`). Le réglage synchronisé du compte n'est pas modifié, la Shield garde ses bandes-annonces. |

## Ressources ajoutées (pas de conflit possible)

- `android/app/src/mobile/res/` : icônes OB Max (mipmaps, adaptive icon sur fond `#080A23`). Elles remplacent celles de `main/res` pour le flavor `mobile`, le seul depuis Moonfin 3.1 (un APK pour téléphones et TV ; le dossier `androidTv/res/` a été retiré). La bannière TV est copiée sous le nom upstream `drawable-nodpi/moonfin_tv_banner.png` : le manifest (`android:banner="@drawable/moonfin_tv_banner"`) reste inchangé.
- Le splash natif Android 12+ (`values-v31/styles.xml`) utilise déjà `@color/ic_launcher_background` et `@mipmap/ic_launcher_foreground` : il passe automatiquement à `#080A23` + icône OB Max, sans modifier les styles.

- `android/app/src/main/kotlin/org/moonfin/androidtv/obmax/ObMaxDevice.kt`, `packages/moonfin_native_video/android/src/main/kotlin/org/moonfin/nativevideo/ObMaxLightBox.kt`, `lib/obmax/obmax_device.dart` : mode « box légère » (détection, tampon Media3, trace mémoire, interface remise à l'endroit sur Vivante). Voir `docs/obmax/TEST_CHECKLIST.md`, section Box légère.
- `.github/README.md` : page d'accueil OB Max du dépôt. GitHub l'affiche à la place du `README.md` de Moonfin, qui reste inchangé.
- `docs/obmax/` : publication (`RELEASE.md`), conception de l'activation (`V2_SPEC.md`), recette (`TEST_CHECKLIST.md`), guide des invités (`guide-installation.html`).
- `packages/audioplayers_linux_disabled/` : remplaçant vide d'`audioplayers_linux` (voir `pubspec.yaml` ci-dessus). À supprimer si OB Max veut un jour du son sur Linux.
- `.github/workflows/obmax-macos.yml` : build du `.dmg` macOS. Les workflows de Moonfin restent dans le dépôt mais sont désactivés dans les réglages GitHub Actions d'`ollivv-hash/obmax`.

## Valeurs privées (hors dépôt)

Le domaine du serveur et l'identifiant d'app désignent le propriétaire : ils ne sont pas dans git. `tools/obmax_private.ps1 -ServerUrl … -EnrollUrl … -AppId …` écrit `lib/obmax/obmax_private.dart`, `android/obmax.properties` et `macos/Runner/Configs/ObMaxPrivate.xcconfig` (modèle : `tools/obmax_private.dart.example`). Les workflows macOS et Windows font de même à partir des secrets `OBMAX_SERVER_URL`, `OBMAX_ENROLL_URL` et `OBMAX_APP_ID` d'`ollivv-hash/obmax`. Le service d'activation lit `PUBLIC_SERVER_URL` dans `server/enroll/.env`, également ignoré.

## Code OB Max hors `lib/obmax/`

- `android/app/src/main/kotlin/org/moonfin/androidtv/obmax/ObMaxInstaller.kt` : installation des mises à jour via `PackageInstaller`.

## Écarts assumés par rapport à la spec

- **OTA** : `lib/data/services/app_update_service.dart` n'est modifié que pour lire les releases OB Max (voir le tableau). Il ne sait qu'ouvrir une page de release (desktop) et reste inactif dans OB Max (aucun `DISTRIBUTION_CHANNEL` n'est passé au build). Le service OB Max (`lib/obmax/ota/obmax_updater.dart`) lit `version.json`, télécharge, vérifie le SHA-256 et installe : réécrire le service upstream aurait créé un gros diff à chaque rebase.
