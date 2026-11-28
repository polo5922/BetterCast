# Serveur de démo BetterCast

Un faux serveur BetterCast **en mémoire**, avec des podcasts fictifs. Il sert aux captures d'écran et aux démos, sans compte réel ni base de données. Il expose la même API que `server/`, et l'app ne voit pas la différence.

## Contenu

- **12 podcasts inventés**, définis dans `lib/catalog.dart`. Leurs pochettes sont générées par `tool/make_covers.py` dans `assets/covers/`.
  - 7 abonnements publics ;
  - 1 flux Patreon premium (Hors-Champs Club) ;
  - 4 podcasts à découvrir.
- Environ 50 épisodes, avec des notes HTML et un chapitrage. Les dates sont relatives au lancement, donc toujours « récentes ».
- Un compte **Alex** (`alex@demo.bettercast.app`). N'importe quel e-mail et mot de passe sont acceptés.
- Des états déjà posés : 3 épisodes en cours, des likés et des écoutés.
- Deux créateurs Patreon, dont un associé.
- L'audio est un WAV silencieux généré à la volée, à la durée de l'épisode (`/audio/<secondes>.wav`). Il gère les requêtes `Range`, donc on peut le lire et le parcourir.
- Toutes les données vivent en mémoire : un redémarrage remet l'état initial.

## Lancer

```
python tools/demo_server/tool/make_covers.py      # une fois (Pillow requis)
cd tools/demo_server
dart pub get
dart run bin/demo_server.dart                     # --port 8787 par défaut
```

## App démo sur un téléphone

La build démo a l'id `com.bettercast.bettercast.demo` et s'appelle « BetterCast Démo ». Elle s'installe à côté de la vraie app, sans toucher à son compte ni à ses données.

```
cd apps/bettercast
flutter build apk --release -P bettercastDemo=true --dart-define=BETTERCAST_SERVER=http://localhost:8787
adb install build/app/outputs/flutter-apk/app-release.apk
adb reverse tcp:8787 tcp:8787
```

`adb reverse` permet au `localhost:8787` du téléphone d'atteindre le PC, en USB comme en débogage Wi-Fi.

## Captures

```
adb exec-out screencap -p > raw/h2.png
python tools/demo_server/tool/clean_screenshots.py raw docs/screenshots
```

`clean_screenshots.py` remplace la barre d'état par une barre neutre « 9:41 », masque la poignée du panneau latéral Samsung, redimensionne en 600 px de large et découpe la carte média du volet de notifications. La correspondance entre noms bruts et noms finaux est dans le dict `shots`.

Après les captures :

```
adb reverse --remove tcp:8787
adb uninstall com.bettercast.bettercast.demo      # si l'app démo n'est plus utile
```
