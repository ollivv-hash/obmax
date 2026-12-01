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

## Box légère (box TV à mémoire limitée)

Une « box légère » est un appareil Android TV qui remplit au moins un de ces critères : `isLowRamDevice`, RAM ≤ 2 Go, GPU Vivante. Appareil de référence : Bouygtel4K (1,5 Go, 32 bits, Vivante GC7000XS). Réglages appliqués **uniquement** sur ces appareils :
- tampon Media3 limité à 24 Mo (15 à 30 s), la limite en octets passant avant la durée ;
- bandes-annonces de la media bar bloquées (affiche fixe), sans modifier le réglage synchronisé du compte ;
- GPU Vivante seulement : interface Flutter remise à l'endroit pendant la lecture (`scaleY=-1` sur les `FlutterImageView` de la composition hybride, sans toucher à la vidéo) ;
- trace mémoire de chaque lecture dans logcat.

Commandes (box : `-s 192.168.1.35:5555`) :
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
