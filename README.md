<p align="center">
  <img src="apps/bettercast/assets/icon/icon.png" width="96" alt="Icône BetterCast" />
</p>

<h1 align="center">BetterCast</h1>

<p align="center">
  <b>Tous tes podcasts, publics et Patreon, au même endroit.</b><br/>
  App Flutter pour Android, Android Auto et Windows, synchronisée par un serveur Dart auto-hébergeable.
</p>

<p align="center">
  <img src="docs/screenshots/06-nouveautes.png" width="230" alt="Nouveautés" />
  <img src="docs/screenshots/07-lecteur.png" width="230" alt="Lecteur" />
  <img src="docs/screenshots/12-podcast.png" width="230" alt="Page podcast" />
</p>

> Les captures sont faites sur un vrai téléphone Android, avec un **serveur de démo et des podcasts fictifs** (noms, auteurs, pochettes et épisodes inventés). Voir [Reproduire les captures](#reproduire-les-captures).

---

## Sommaire

- [Le projet en bref](#le-projet-en-bref)
- [Fonctionnalités](#fonctionnalités)
- [Captures d'écran](#captures-décran)
- [Architecture](#architecture)
- [Choix techniques](#choix-techniques)
- [Stack](#stack)
- [Installer et lancer](#installer-et-lancer)
- [Reproduire les captures](#reproduire-les-captures)
- [Tests](#tests)
- [Limites et pistes](#limites-et-pistes)

---

## Le projet en bref

Les applis de podcasts grand public gèrent mal deux choses : les **flux privés Patreon** (épisodes réservés aux membres), et la **reprise d'écoute entre appareils** (téléphone, voiture, PC). BetterCast fait les deux :

- **Un seul fil** pour les podcasts publics et les épisodes Patreon, avec un badge « Premium » sur les seconds.
- **Un serveur à soi.** Il rafraîchit les flux en tâche de fond, envoie les notifications et garde la position de chaque épisode. On reprend exactement là où on s'était arrêté, sur n'importe quel appareil.
- **Une expérience native partout** : Material 3 sur Android, Android Auto dans la voiture, une vraie mise en page desktop sur Windows.

| | |
|---|---|
| **Plateformes** | Android 7.0+ (téléphone + Android Auto), Windows 10/11 |
| **Code** | Monorepo Dart : app Flutter (~7 600 lignes), serveur (~2 300), cœur partagé (~1 200), serveur de démo |
| **Serveur** | API REST + worker, PostgreSQL, Docker Compose avec Caddy (HTTPS automatique) |
| **Langue de l'interface** | Français |

---

## Fonctionnalités

### Écoute
- **Lecteur complet** : -15 s / +30 s, vitesse de 0,8x à 2,5x, minuterie de sommeil, file d'attente, barre de progression déplaçable.
- **Audio ou vidéo** : pour les podcasts vidéo, on bascule de l'un à l'autre sans perdre la position.
- **Reprise partout** : la position est envoyée au serveur pendant l'écoute (règle « la dernière écriture gagne ») et récupérée sur les autres appareils.
- **Mini-lecteur** persistant, qui s'ouvre en plein écran avec une animation partagée de la pochette. On le ferme en le glissant vers le bas.

### Découverte et bibliothèque
- **Nouveautés** : « Reprendre l'écoute » en tête, puis les derniers épisodes de tous les abonnements.
- **Découvrir** : thèmes, tendances par genre et recherche dans l'annuaire [Podcast Index](https://podcastindex.org). Les résultats sont aussi tirés de la base locale du serveur, sans tenir compte des accents.
- **Bibliothèque** : abonnements en grille, épisodes en cours, likés et téléchargés.
- **Import et export OPML**, pour quitter une autre app sans tout ressaisir.
- **Flux RSS privés** : coller un lien privé suffit. Il est chiffré côté serveur et n'est jamais renvoyé au client.

### Patreon
- **Connexion OAuth** passée par le serveur : le secret client ne quitte jamais le VPS.
- Les créateurs soutenus s'affichent. Il suffit d'associer chacun à son lien RSS privé.
- Les épisodes réservés aux membres arrivent dans le fil avec les autres.

### Hors ligne
- **Téléchargements** manuels ou automatiques, podcast par podcast (de 1 à 10 derniers épisodes), en Wi-Fi uniquement si on le souhaite.
- Les **pochettes sont téléchargées** avec les épisodes. Les pages gardent leurs couleurs et la notification garde son image, même sans réseau.
- **Détection réelle du réseau.** Un Wi-Fi sans Internet n'est pas considéré comme « en ligne » : l'état est confirmé par une requête au serveur.
- **Mode hors ligne automatique** : l'app démarre sur ses données locales (SQLite), et les épisodes non téléchargés sont grisés.
- **Synchronisation au retour du réseau** : les positions en attente sont envoyées, puis le fil est rafraîchi.

### Android
- **Notification et écran de verrouillage** façon lecteur Android 13+ : pochette en fond, barre de progression déplaçable, boutons -15 s, play/pause, +30 s et vitesse.
- **Bluetooth et volant** : « précédent » recule de 15 s, « suivant » avance de 30 s (ou passe à l'épisode suivant s'il y a une file d'attente).
- **Android Auto** : 4 onglets (Accueil, Abonnements, Likés, Téléchargés), une grande tuile « Reprendre » et une barre de progression sur chaque épisode.
- **Notifications push** (Firebase Cloud Messaging) à la sortie d'un nouvel épisode.

### Windows
- **Mise en page desktop** au-delà de 840 px :
  - une barre latérale avec la recherche et la liste des abonnements ;
  - les grilles s'adaptent à la largeur de la fenêtre ;
  - les pages podcast et épisode passent sur deux colonnes.
- **Barre de lecture pleine largeur** avec volume et vitesse. Le **lecteur détaillé** s'ouvre en panneau latéral.
- **Raccourcis clavier** : espace (lecture/pause), flèches (±15 s), Ctrl+F (recherche).
- **Contrôles média Windows** (SMTC) : touches multimédia du clavier et panneau du système.
- Notifications des nouveaux épisodes par **Server-Sent Events** tant que l'app est ouverte.

### Finitions
- **On-boarding** en 4 étapes :
  - présentation ;
  - permissions (notifications, téléchargements en Wi-Fi) ;
  - premiers abonnements par thème, ou import OPML ;
  - connexion Patreon.
- **Pages teintées par la pochette** : la couleur dominante de l'image colore la page du podcast et le lecteur.
- **Animations Material** :
  - fondu entre les onglets ;
  - axe partagé entre les pages ;
  - apparition des listes en cascade ;
  - bouton play/pause qui se transforme.
  - Toutes respectent le réglage système « réduire les animations ».

---

## Captures d'écran

### On-boarding
<p>
  <img src="docs/screenshots/01-connexion.png" width="200" alt="Connexion" />
  <img src="docs/screenshots/02-onboarding-bienvenue.png" width="200" alt="Bienvenue" />
  <img src="docs/screenshots/03-onboarding-notifications.png" width="200" alt="Permissions" />
  <img src="docs/screenshots/04-onboarding-abonnements.png" width="200" alt="Premiers abonnements" />
  <img src="docs/screenshots/05-onboarding-patreon.png" width="200" alt="Patreon" />
</p>

Connexion (serveur officiel ou auto-hébergé), présentation, permissions, premiers abonnements par thème ou par import OPML, puis Patreon.

### Écouter
<p>
  <img src="docs/screenshots/06-nouveautes.png" width="200" alt="Nouveautés" />
  <img src="docs/screenshots/07-lecteur.png" width="200" alt="Lecteur" />
  <img src="docs/screenshots/14-episode.png" width="200" alt="Épisode" />
</p>

Le fil « Nouveautés » avec la reprise d'écoute et la progression de chaque épisode. Le lecteur plein écran est teinté par la pochette. La page d'un épisode affiche ses notes en HTML et son chapitrage.

<p>
  <img src="docs/screenshots/17-notification.png" width="420" alt="Lecteur dans les notifications" />
</p>

Le lecteur dans le volet des notifications d'Android, avec les boutons -15 s, +30 s et vitesse.

### Découvrir
<p>
  <img src="docs/screenshots/08-decouvrir.png" width="200" alt="Découvrir" />
  <img src="docs/screenshots/09-recherche.png" width="200" alt="Recherche" />
  <img src="docs/screenshots/12-podcast.png" width="200" alt="Page podcast" />
  <img src="docs/screenshots/13-podcast-episodes.png" width="200" alt="Épisodes d'un podcast" />
</p>

Thèmes, tendances, recherche, et la page d'un podcast : abonnement, notifications, téléchargement automatique et liste des épisodes.

### Bibliothèque et réglages
<p>
  <img src="docs/screenshots/10-bibliotheque.png" width="200" alt="Bibliothèque" />
  <img src="docs/screenshots/11-likes.png" width="200" alt="Likés" />
  <img src="docs/screenshots/15-reglages.png" width="200" alt="Réglages" />
  <img src="docs/screenshots/16-patreon.png" width="200" alt="Patreon" />
</p>

Les abonnements (le badge étoile indique un flux Patreon), les épisodes likés, les réglages (OPML, flux privé, téléchargements) et la gestion des créateurs Patreon.

---

## Architecture

```
BetterCast/
├── apps/bettercast/          App Flutter (Android, Android Auto, Windows)
│   └── lib/
│       ├── core/             API, base locale SQLite, réseau, téléchargements, cache d'images
│       ├── features/         Écrans : auth, onboarding, feed, discover, library, settings, patreon
│       ├── player/           Lecteur media_kit, AudioHandler (notification, Bluetooth, Android Auto), SMTC Windows
│       └── ui/               Thème, animations, composants, mise en page desktop
├── server/                   API REST (shelf) + worker de rafraîchissement des flux
├── packages/bettercast_core/ Code partagé app ↔ serveur : modèles, DTO, parseurs RSS / OPML
├── tools/demo_server/        Faux serveur en mémoire avec des podcasts fictifs (captures, démos)
├── docker-compose.yml        postgres + api + worker + caddy
└── SELF_HOSTING.md           Guide d'hébergement pas à pas
```

```mermaid
flowchart LR
  subgraph Clients
    A[Android<br/>+ Android Auto]
    W[Windows]
  end
  subgraph Serveur["Serveur (Docker)"]
    C[Caddy<br/>HTTPS] --> API[API shelf]
    WK[Worker<br/>flux RSS]
    API --> PG[(PostgreSQL)]
    WK --> PG
  end
  A -- REST + JWT --> C
  W -- REST + SSE --> C
  WK -- ETag / If-Modified-Since --> RSS[Flux RSS publics<br/>et Patreon]
  API -- recherche --> PI[Podcast Index]
  API -- OAuth --> PT[Patreon]
  API -- push --> FCM[Firebase<br/>Cloud Messaging] --> A
```

### Le serveur
- **API REST** (une trentaine de routes) :
  - comptes ;
  - abonnements, fil, états d'épisodes ;
  - recherche et tendances ;
  - OPML ;
  - appareils ;
  - Patreon ;
  - flux SSE.
- **Worker** : il rafraîchit les flux dus toutes les 20 minutes, 4 en parallèle. Il utilise des requêtes conditionnelles (`ETag` / `If-Modified-Since`) pour ne pas retélécharger un flux qui n'a pas changé. Quand un épisode sort, il notifie les abonnés (FCM et SSE).
- **PostgreSQL** : utilisateurs, refresh tokens, podcasts, épisodes, abonnements, états d'écoute, appareils, comptes et campagnes Patreon. Les migrations sont versionnées et appliquées au démarrage.
- L'API et le worker peuvent tourner dans deux conteneurs, ou dans un seul processus (`--all`) pour le développement.

### Le code partagé
`bettercast_core` est importé à la fois par l'app et par le serveur. Il contient :
- les modèles et DTO JSON, avec un seul contrat pour les deux côtés ;
- le parseur RSS (iTunes, `podcast:` namespace, enclosures audio/vidéo, transcriptions) ;
- le parseur et le générateur OPML ;
- l'identifiant stable des épisodes.

### L'app
- **État** : Riverpod. **Navigation** : go_router, avec redirections (connexion, on-boarding) et un shell à onglets.
- **Données locales** : SQLite. On y trouve le cache du fil et des épisodes, les positions marquées « à synchroniser » et les téléchargements.
- **Lecture** : media_kit (audio et vidéo) piloté par un `AudioHandler` audio_service. C'est lui qui expose la MediaSession Android : notification, écran de verrouillage, Bluetooth et l'arborescence Android Auto.
- **Téléchargements** en arrière-plan avec background_downloader. Ils continuent si l'app est fermée.

---

## Choix techniques

| Sujet | Choix | Pourquoi |
|---|---|---|
| Sync des positions | « La dernière écriture gagne », avec horodatage client et marqueur « dirty » local | Simple, robuste hors ligne, pas de conflit visible pour une position de lecture |
| Hors ligne | SQLite local + file d'envoi + détection réseau confirmée par le serveur | L'app reste utilisable dans le métro, et un Wi-Fi captif n'est pas pris pour une connexion |
| Flux privés | Chiffrés au repos en **AES-256-GCM**, jamais renvoyés au client | Le lien RSS Patreon vaut un mot de passe |
| Mots de passe | **Argon2id** (paramètres OWASP) | Résistant au cassage sur GPU |
| Sessions | JWT d'accès de 15 min + refresh tokens en base, révocables | Déconnexion à distance possible |
| Patreon OAuth | Flux côté serveur, état anti-CSRF stocké en base | Le secret client ne quitte jamais le VPS |
| Abus | Limitation de débit par IP (10 essais / min sur l'authentification) | Protège la connexion et l'inscription |
| Rafraîchissement | Requêtes conditionnelles, concurrence bornée | Économise la bande passante des hébergeurs de podcasts |
| Partage de code | Paquet Dart commun app/serveur | Un seul parseur RSS et un seul format JSON |

---

## Stack

**App** : Flutter 3, Dart 3, Riverpod 3, go_router, dio, media_kit, audio_service, audio_session, background_downloader, sqlite3, flutter_secure_storage, connectivity_plus, animations, firebase_messaging, flutter_local_notifications, smtc_windows, google_fonts, flutter_widget_from_html_core.

**Serveur** : Dart, shelf + shelf_router, postgres, cryptography (Argon2id, AES-GCM), dart_jsonwebtoken, googleapis_auth (FCM v1), Docker, Caddy.

**Outillage** : `dart analyze` / `flutter analyze`, tests unitaires, Python + Pillow pour les pochettes et les captures de démo.

---

## Installer et lancer

### 1. Serveur

Par défaut, l'app se connecte au serveur officiel, `https://bettercast.gameanddev.cloud`. Pour héberger le tien, suis **[SELF_HOSTING.md](SELF_HOSTING.md)**. En résumé :

1. Pointe un nom de domaine vers le VPS.
2. Copie `.env.example` en `.env`, puis remplis-le :
   - `DOMAIN`, `PUBLIC_URL` (`https://ton-domaine`) ;
   - `POSTGRES_PASSWORD`, `JWT_SECRET` (`openssl rand -base64 48`) ;
   - `ENCRYPTION_KEY` (`openssl rand -base64 32`). Elle chiffre les URL RSS privées : **ne la perds pas**.
   - `PODCAST_INDEX_KEY` / `PODCAST_INDEX_SECRET` : clés gratuites sur https://api.podcastindex.org ;
   - `PATREON_CLIENT_ID` / `PATREON_CLIENT_SECRET` : crée un client sur https://www.patreon.com/portal/registration/register-clients, avec la redirect URI `https://ton-domaine/patreon/oauth/callback` ;
   - `FCM_SERVICE_ACCOUNT_JSON` : le JSON du compte de service Firebase, sur une seule ligne. Facultatif : sans lui, pas de push Android.
   - `ALLOW_REGISTRATION=false` une fois ton compte créé.
3. Lance la stack :
   ```
   docker compose up -d --build
   ```

En local, sans Docker, il faut un Postgres et `cd server && dart run bin/server.dart --all` (API + worker dans le même processus).

### 2. App

Il faut le Flutter SDK, puis `cd apps/bettercast && flutter pub get`.

#### Windows
```
flutter run -d windows
```
Prérequis : Visual Studio avec la charge « Développement Desktop en C++ », et Rust (`rustup`) pour `smtc_windows`.

#### Android
1. Installe les cmdline-tools du SDK Android, puis lance `flutter doctor --android-licenses`.
2. Push FCM (facultatif) : crée une app Android `com.bettercast.bettercast` dans un projet Firebase, puis écris `firebase.json` :
   ```json
   { "FIREBASE_API_KEY": "...", "FIREBASE_APP_ID": "1:...:android:...", "FIREBASE_SENDER_ID": "...", "FIREBASE_PROJECT_ID": "..." }
   ```
3. Lance l'app :
   ```
   flutter run --dart-define-from-file=firebase.json
   ```

Pour Android Auto, active le mode développeur de l'app Android Auto, puis teste avec le Desktop Head Unit (DHU) du SDK.

`--dart-define=BETTERCAST_SERVER=https://ton-domaine` préremplit l'adresse du serveur sur l'écran de connexion.

### 3. Patreon

Dans Réglages → Patreon, clique sur « Connecter Patreon » : l'OAuth passe par ton serveur, et le secret ne quitte jamais le VPS. Tes créateurs s'affichent alors. Pour chacun, colle ton lien RSS privé (page du créateur → « Écouter sur d'autres applis »). Il est chiffré au repos et n'est jamais renvoyé au client.

---

## Reproduire les captures

Les captures n'utilisent aucune donnée réelle. `tools/demo_server` est un faux serveur BetterCast **en mémoire**, qui respecte la même API que le vrai :
- 12 podcasts fictifs, avec leurs pochettes générées par script ;
- environ 50 épisodes ;
- un compte « Alex » déjà abonné, avec des épisodes en cours, likés et écoutés ;
- deux créateurs Patreon ;
- un fichier audio silencieux généré à la volée, qu'on peut lire et parcourir.

Il tourne sur le PC, et une **build « démo »** de l'app s'installe à côté de la vraie, sans y toucher. Le détail est dans [tools/demo_server/README.md](tools/demo_server/README.md). En bref :

```
# 1. Pochettes fictives (Pillow)
python tools/demo_server/tool/make_covers.py

# 2. Serveur de démo sur le port 8787
cd tools/demo_server && dart pub get && dart run bin/demo_server.dart

# 3. App démo (id com.bettercast.bettercast.demo, nom « BetterCast Démo »)
cd apps/bettercast
flutter build apk --release -P bettercastDemo=true --dart-define=BETTERCAST_SERVER=http://localhost:8787
adb install build/app/outputs/flutter-apk/app-release.apk

# 4. Le téléphone joint le serveur du PC par USB / Wi-Fi debug
adb reverse tcp:8787 tcp:8787
```

On se connecte avec n'importe quel e-mail et mot de passe. Ensuite, `adb exec-out screencap -p > shot.png` prend chaque capture, et `tools/demo_server/tool/clean_screenshots.py` nettoie la barre d'état et redimensionne.

---

## Tests

```
cd packages/bettercast_core && dart test   # parseurs RSS / OPML
cd server && dart test                     # Argon2id, AES-GCM
cd apps/bettercast && flutter test         # base locale SQLite
```

---

## Limites et pistes

- Les exclusivités Spotify sont inaccessibles, faute de flux audio public. Pour le reste, l'import OPML suffit.
- Pas encore de version iOS / macOS : l'app est écrite en Flutter, mais la lecture en arrière-plan et le packaging restent à faire.
- **V2** :
  - affichage synchronisé des transcriptions (`podcast:transcript`, déjà parsé et stocké) ;
  - chapitres cliquables ;
  - statistiques d'écoute.
