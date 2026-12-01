# OB Max v1 — recette

**Résultat (18/10/2026) : recette complète validée**, R1 à R14 sur le téléphone (en 4G) et sur la Shield, en build release signé : v1.0.0, puis v1.0.1 installée par l'OTA (R12). La v1.0.1 a aussi validé le nouvel écran de chargement et l'administration sur la Shield (R13).

Conditions : **build release signé** (voir `RELEASE.md`, dans ce dossier), téléphone **en 4G** (Wi-Fi coupé), Shield sur le réseau maison. Avant chaque série sur un appareil branché : `adb -s <device> logcat -c`.

Pour une install neuve, désinstaller d'abord toute version précédente d'OB Max.

| # | Test | Mobile | Shield | Comment vérifier |
|---|---|---|---|---|
| R1 | Install neuve : splash animé, puis écran certificat (pas de sélection de serveur) | ✅ | ✅ | Fond, étoile qui rebondit, allumage horaire depuis la pointe, halo doré, OB puis MAX, reflet sur le texte. Puis « Installer votre certificat », sans aucune saisie d'URL. |
| R2 | Import `.p12` (fichier sur mobile, QR sur TV), puis login / Quick Connect | ✅ | ✅ | Mobile : mauvais mot de passe → message clair, bon mot de passe → « Connexion au serveur… » puis utilisateurs. TV : QR + URL LAN, page d'envoi en français sur le téléphone. Tester aussi un fichier non `.p12`. |
| R3 | Thème OB Max partout, aucune mention « Moonfin » hors *À propos > Licences*, tout en français | ✅ | ✅ | Fond bleu nuit, focus or sur les vignettes, bouton « Lire » or, logo OB Max en haut à gauche. Téléphone réglé en anglais : l'app reste en français. |
| R4 | Accueil : ordre des sections conforme, media bar avec bandes-annonces | ✅ | ✅ | Media bar plein écran, puis Mes médias, Continuer de regarder, À suivre, Ajouts récents Films / Séries / Concerts (ordre des bibliothèques du serveur). |
| R5 | Livres, Musique, Live TV, jeux, Seerr, Cast, lecteur externe, multi-serveur absents | ✅ | ✅ | Navigation, Mes médias, fiche (pas de bouton Cast), lecteur (pas de bouton Cast), menu utilisateur (pas de « Sélectionner un serveur »). |
| R6 | Réglages : uniquement les éléments du §8.3 | ✅ | ✅ | Compte et sécurité, Lecture, Personnalisation, À propos (+ Administration pour un admin). Pas de barre de recherche. |
| R7 | Lecture direct play, 4K DV sur la Shield, **fluide en release** | ✅ | ✅ | Même film que le spike (Avatar 2, DV P7) : pas de saccades. |
| R8 | Sous-titres externes, changement de piste audio, seek, reprise | ✅ | ✅ | Quitter puis revenir : la reprise propose la bonne position. |
| R9 | Contrôle à distance depuis le web Jellyfin (WebSocket) | ✅ | ✅ | « Lire sur » l'appareil, pause / lecture / arrêt depuis le web. |
| R10 | Redémarrage de l'appareil : reconnexion sans réimporter le certificat | ✅ | ✅ | Redémarrer, lancer OB Max : splash puis accueil directement. |
| R11 | Téléchargement d'un épisode, app tuée puis relancée | ✅ | — | Le téléchargement reprend ou se termine ; lecture hors ligne possible. |
| R12 | OTA : publication d'une 1.0.1 de test, détection, téléchargement, vérification SHA, installation, données conservées | ✅ | ✅ | *À propos > Rechercher une mise à jour* : dialog en français, barre de progression, demande d'autorisation « sources inconnues » la première fois, installation, puis toujours connecté. |
| R13 | Admin Jellyfin : panneau admin visible ; compte non admin : masqué | ✅ | ✅ | *Réglages > Administration* pour un admin, absent pour les autres. Sur la Shield, les écrans ne sont pas adaptés à la télécommande : vérifier qu'on peut au moins naviguer et revenir. |
| R14 | Dashboard Jellyfin : le client apparaît comme « OB Max » | ✅ | ✅ | Tableau de bord > Appareils / Activité. |

## 2.2 — Son au démarrage

Spec : `docs/obmax/SON_SPLASH_SPEC.md`. Lecture par `audioplayers` (flux média, sans focus audio sur Android, catégorie `ambient` sur iOS). Pas de son sur Linux, le web ni l'Apple TV.

| # | Test | Android tél. | Shield | Box 32 bits | Windows | Mac | Comment vérifier |
|---|---|---|---|---|---|---|---|
| J1 | Démarrage à froid : son synchronisé | ☐ | ☐ | ☐ | ☐ | ☐ | « ah » à l'allumage de l'étoile, « aaahhh » + impact à l'arrivée de OB / MAX. Tuer l'app (pas seulement la quitter) avant chaque essai. |
| J2 | Retour depuis l'arrière-plan : pas de son | ☐ | ☐ | ☐ | ☐ | ☐ | Accueil, bouton Home, rouvrir OB Max depuis les apps récentes. |
| J3 | Splash passé par une touche / un tap : fondu puis silence | ☐ | ☐ | ☐ | ☐ | ☐ | Appuyer pendant l'animation, une fois l'app prête (deuxième lancement) : le son s'éteint en 150 ms, sans clic. |
| J4 | Réglage désactivé : aucun son | ☐ | ☐ | ☐ | ☐ | ☐ | *Personnalisation > Son au démarrage* désactivé, tuer puis relancer. |
| J5 | Téléphone en silencieux / vibreur : aucun son | ☐ | — | — | — | — | Tester les deux modes. |
| J6 | Musique en cours dans une autre app : pas coupée | ☐ | — | — | — | — | Lancer Spotify/Deezer puis OB Max : la musique continue (aucun focus audio demandé, elle n'est même pas baissée). |
| J7 | Box lente : pas de décalage audible, splash jamais bloqué | — | — | ☐ | — | — | Depuis la 2.2.1, un son prêt après 300 ms démarre quand même, calé sur l'animation, jusqu'à 700 ms de retard ; au-delà, le splash reste muet. `adb logcat \| grep "OB Max splash sound"` donne la raison. |
| J8 | Build release : contrôle ABI de `release.ps1` OK, taille APK notée | ☐ | ☐ | ☐ | — | — | Comparer avec la 2.0.5 : ________ Ko de plus (attendu : moins de 100 Ko). |

## Box légère (box TV à mémoire limitée)

Une « box légère » est un appareil Android TV qui remplit au moins un de ces critères : `isLowRamDevice`, RAM ≤ 2 Go, GPU Vivante. Appareil de référence : Bouygtel4K (1,5 Go, 32 bits, Vivante GC7000XS). Réglages appliqués **uniquement** sur ces appareils :
- tampon Media3 limité à 24 Mo (15 à 30 s), la limite en octets passant avant la durée ;
- bandes-annonces de la media bar bloquées (affiche fixe), sans modifier le réglage synchronisé du compte ;
- GPU Vivante seulement : interface Flutter remise à l'endroit pendant la lecture (`scaleY=-1` sur les `FlutterImageView` de la composition hybride, sans toucher à la vidéo) ;
- trace mémoire de chaque lecture dans logcat.

Commandes (box : `-s <ip-de-la-box>:5555`) :
- détection : `adb logcat -d -s ObMaxDevice` → `box légère=oui|non (modèle=…, RAM=…, lowRam=…, GPU=…)` ;
- mémoire pendant la lecture : `adb logcat -d -s ObMaxLightBox` (étapes `player-created`, `decoder …`, `first-frame`, `first-frame+30s`), puis `adb shell dumpsys meminfo <package>` ;
- sur cette box, le zram absorbe une grande part de la mémoire : relever **PSS et SwapPss**. Les tampons GPU (environ 25 Mo par ImageReader) n'apparaissent pas dans la ligne « Graphics ».

Référence avant correctif (Bouygtel4K, film 4K, OSD affiché) : PSS 176 Mo + SwapPss 75 Mo ; OSD masqué : 170 + 53 Mo.

| # | Test | Box Bouygues | Shield | Téléphone |
|---|---|---|---|---|
| L1 | Détection : box légère = oui sur la Bouygues, non ailleurs (log de démarrage) | ☐ | ☐ | ☐ |
| L2 | Lecture : interface (OSD, contrôles) à l'endroit, vidéo toujours à l'endroit | ☐ | ☐ | ☐ |
| L3 | 3 films 4K récents enchaînés (dont un DV 8.6) sans plantage | ☐ | — | — |
| L4 | Mémoire en lecture 4K : PSS < 150 Mo (et PSS + SwapPss relevés) | ☐ | — | — |
| L5 | Seek, reprise, sous-titres externes, pistes audio | ☐ | ☐ | ☐ |
| L6 | Shield : 4K Dolby Vision, bandes-annonces, rendu **strictement identiques à avant** | — | ☐ | — |
| L7 | Téléphone : aucun changement visible | — | — | ☐ |
| L8 | Si APK séparé : l'OTA sert la bonne variante à chaque appareil, certificat conservé (sans objet : un seul APK, détection à l'exécution) | — | — | — |

## En cas d'échec

Voir les commandes `logcat` de `SPIKE_REPORT.md` §4. Côté serveur, une ligne Caddy `TLS handshake error … client didn't provide a certificate` signe un problème de certificat.

# OB Max 2.1.0 — recette (rattrapage Moonfin 3.0.0)

À faire en **build release signé** (`tools/release.ps1 -Version 2.1.0 -NoPublish -MacOS -Windows`, depuis la branche `sync/upstream-3.0.0`). Avant de commencer, mettre à jour le plugin **Moonbase en 3.0.0** sur Jellyfin : Moonfin 3.0 le recommande, mais l'app ne l'exige pas. Détail du rattrapage : [`SYNC_REPORT_3.0.0.md`](SYNC_REPORT_3.0.0.md).

**S2 est bloquant** : aucune publication tant qu'il n'est pas validé sur toutes les plateformes.

| # | Test | Android tél. | Shield | Box 32 bits | Windows | Mac | Notes |
|---|---|---|---|---|---|---|---|
| S1 | Build OK, contrôle ABI de `release.ps1` passé, signature avec lignage vérifiée | ☐ | ☐ | ☐ | ☐ | ☐ | Récapitulatif de `release.ps1` : deux ABI par APK, aucune `.so` présente pour une seule ABI. |
| S2 | **Mise à jour OTA depuis la 2.0.5** : certificat conservé, session conservée, pas de réactivation | ☐ | ☐ | ☐ | ☐ | ☐ | Le stockage des certificats est le même qu'en 2.0.5 (même fichier, mêmes clés). |
| S3 | Installation neuve : activation par code, puis login | ☐ | ☐ | — | ☐ | ☐ | |
| S4 | Lecture direct play, seek, reprise, sous-titres externes, pistes audio | ☐ | ☐ | ☐ | ☐ | ☐ | Windows : Moonfin 3.0 lit désormais dans la fenêtre native de mpv par défaut. |
| S5 | 4K Dolby Vision fluide | — | ☐ | — | — | — | |
| S6 | Lecture à distance (4G / hors LAN) sans coupure « Chargement… » | ☐ | — | — | ☐ | ☐ | |
| S7 | Contrôle à distance depuis le web Jellyfin (WebSocket) | ☐ | ☐ | ☐ | ☐ | ☐ | |
| S8 | Seerr : demande depuis un compte non admin | ☐ | ☐ | — | ☐ | ☐ | Statut « En attente » et notification Discord. |
| S9 | Interface 100 % en français, aucune mention « Moonfin » hors Licences, fonctions masquées toujours absentes | ☐ | ☐ | ☐ | ☐ | ☐ | Absents : musique, livres, Live TV, jeux, RomM, Cast, lecteur externe, Plex, ajout de serveur, liens IMDb/TMDB/réseaux sociaux sur les fiches des acteurs, critiques TMDB. |
| S10 | Nouveautés upstream classées « Garder » : fonctionnent avec le mTLS | ☐ | ☐ | ☐ | ☐ | ☐ | Lecteur : bouton Épisodes, décalages audio et sous-titres, deux sous-titres, nouvel écran Infos de lecture. Mini-lecteur (Mac, Windows). PIN synchronisé, QR Quick Connect. |
| S11 | Panneau admin : visible pour un admin, masqué sinon | ☐ | ☐ | — | ☐ | ☐ | Panneau refait par Moonfin 3.0. |
| S12 | Mac : mpv par défaut, choix utilisateur conservé | — | — | — | — | ☐ | Jamais touché → mpv ; désactivé à la main en 2.0.5 → reste désactivé. |
| S13 | Dashboard Jellyfin : le client apparaît comme « OB Max », version 2.1.0 | ☐ | ☐ | ☐ | ☐ | ☐ | |
| S14 | *Personnalisation > Affichage* : la taille des visuels change les affiches de l'accueil ; type de rangée, espacement et taille de l'interface s'appliquent | ☐ | ☐ | ☐ | ☐ | ☐ | Moonfin 3.0 a réduit de moitié les affiches Modernes : « Très grande » ou « Grands-parents » s'approche de la 2.0.5. |

# OB Max 2.3.0 — recette (rattrapage Moonfin 3.1.1)

Rapport : [`SYNC_REPORT_3.1.1.md`](SYNC_REPORT_3.1.1.md). **Un seul APK** pour téléphones et TV (`obmax-android-x.y.z.apk`). Build release signé. Mettre à jour le plugin Moonbase sur Jellyfin avant.

| # | Test | Android tél. | Shield | Box 32 bits | Windows | Mac | Comment vérifier |
|---|---|---|---|---|---|---|---|
| T1 | Build OK, contrôle ABI de `release.ps1`, signature avec lignage | ☐ | ☐ | ☐ | ☐ | ☐ | Récapitulatif du script : un APK, arm64-v8a + armeabi-v7a, `version.json` avec `mobile` et `androidTv` sur le même fichier. |
| T2 | **OTA depuis la 2.2.1** : certificat et session conservés, pas de réactivation | ☐ | ☐ | ☐ | ☐ | ☐ | **Bloquant.** Sur TV, la 2.2.1 lit la clé `androidTv` et reçoit l'APK unique ; l'app redémarre en interface TV. |
| T3 | Interface TV choisie au lancement (APK unique) | — | ☐ | ☐ | — | — | Navigation télécommande, bannière OB Max dans le lanceur, lecture 4K DV fluide. |
| T4 | Installation neuve : activation par code, puis login | ☐ | ☐ | — | ☐ | ☐ | |
| T5 | Lecture direct play, seek, reprise, sous-titres externes, pistes audio | ☐ | ☐ | ☐ | ☐ | ☐ | Sous mpv (Mac, Windows), changer d'épisode avec une autre disposition des pistes. |
| T6 | Lecture à distance (4G / hors LAN) | ☐ | — | — | ☐ | ☐ | |
| T7 | Contrôle à distance depuis le web Jellyfin (WebSocket) | ☐ | ☐ | ☐ | ☐ | ☐ | |
| T8 | Seerr : demande depuis un compte non admin | ☐ | ☐ | — | ☐ | ☐ | |
| T9 | Réglages : onglets OB Max (Compte et sécurité, Lecture, Demandes, Personnalisation, À propos, + Administration), pas de recherche, pas d'aperçu | ☐ | ☐ | ☐ | ☐ | ☐ | *Personnalisation > Affichage* : le style « Carrousel » est proposé. |
| T10 | Interface 100 % en français, aucune mention « Moonfin » hors Licences ; Silo, mini-jeux, Live TV, multi-serveur absents | ☐ | ☐ | ☐ | ☐ | ☐ | Menu utilisateur et écran du serveur : pas de « Sélectionner un serveur ». |
| T11 | Nouveautés gardées : calendrier, watch party, badges, media bar « Nouveautés » | ☐ | ☐ | ☐ | ☐ | ☐ | Watch party entre deux appareils, à travers le mTLS. |
| T12 | Son au démarrage toujours là (J1) | ☐ | ☐ | ☐ | ☐ | ☐ | |
| T13 | Dashboard Jellyfin : « OB Max », version 2.3.0 | ☐ | ☐ | ☐ | ☐ | ☐ | |
| T14 | Accueil : après les derniers ajouts, *Top films / Top séries en streaming du jour*, *Films les plus attendus*, *Nouveautés en numérique*, titres en français | ☐ | ☐ | ☐ | ☐ | ☐ | Clés MDBList et TMDB renseignées dans Moonbase. Sans elles, les lignes sont absentes, sans erreur. |
| T15 | TV sans HDR (ou sans Dolby Vision) : un épisode Dolby Vision (*Les Anneaux de pouvoir* S03E01) démarre en lecture directe, les sauts avant et arrière tiennent leur position | ☐ | ☐ | ☐ | ☐ | ☐ | Shield sur une TV SDR. Dans le dashboard Jellyfin : *DirectPlay*, aucun ffmpeg lancé. |
