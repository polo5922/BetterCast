import 'package:bettercast_core/bettercast_core.dart';

/// Placeholder replaced by the request origin (e.g. http://10.0.2.2:8787)
/// when a response is sent, so covers and audio resolve from any client.
const base = '{BASE}';

class Show {
  const Show({
    required this.slug,
    required this.title,
    required this.author,
    required this.description,
    required this.genre,
    required this.category,
    required this.everyDays,
    required this.firstHoursAgo,
    required this.episodes,
    this.subscribed = true,
    this.premium = false,
  });

  final String slug;
  final String title;
  final String author;
  final String description;
  final String genre;
  final String category;
  final int everyDays;
  final int firstHoursAgo;

  /// (title, summary, minutes), newest first.
  final List<(String, String, int)> episodes;
  final bool subscribed;
  final bool premium;

  String get feedUrl => 'https://demo.bettercast.invalid/feeds/$slug.xml';
  String get id => premium ? stableId(['private', slug]) : Podcast.idFor(feedUrl);
}

/// Fictional shows. Every name, author and episode is made up.
const shows = [
  Show(
    slug: 'cafe-code',
    title: 'Café Code',
    author: 'Inès & Hugo',
    description:
        'Chaque semaine, deux développeurs discutent outils, architecture et vie d’équipe, autour d’un café.',
    genre: '1318',
    category: 'Technologie',
    everyDays: 7,
    firstHoursAgo: 5,
    episodes: [
      ('#58 · Flutter sur desktop : retour d’expérience', 'Sidebar, raccourcis clavier, fenêtres redimensionnables : ce qui change quand une app mobile arrive sur Windows.', 52),
      ('#57 · Synchroniser hors ligne sans douleur', 'Last-write-wins, files d’attente et horloges : comment garder deux appareils d’accord.', 47),
      ('#56 · Le self-hosting en 2026', 'Docker Compose, Caddy, sauvegardes : héberger ses propres services sans y passer ses week-ends.', 61),
      ('#55 · Revue de code : l’art de dire non', 'Comment faire des retours utiles, et pourquoi la meilleure PR est souvent la plus petite.', 44),
      ('#54 · Animations qui ont du sens', 'Transitions partagées, mouvement réduit : animer pour guider l’œil, pas pour décorer.', 39),
      ('#53 · Tests : combien c’est assez ?', 'Pyramide, trophée, ou rien du tout ? Nos règles pour tester sans ralentir.', 55),
    ],
  ),
  Show(
    slug: 'hors-champs',
    title: 'Les Hors-Champs',
    author: 'Collectif Hors-Champs',
    description:
        'Le podcast qui parle de cinéma et de séries comme entre amis : critiques, coulisses et débats passionnés.',
    genre: '1309',
    category: 'Cinéma & séries',
    everyDays: 4,
    firstHoursAgo: 20,
    episodes: [
      ('Les films de casse : pourquoi on adore', 'Plans parfaits, équipes improbables et twist final : décryptage d’un genre qui ne vieillit pas.', 98),
      ('Séries de l’automne : notre tri', 'Ce qui vaut le coup, ce qu’on a abandonné au deuxième épisode, et la pépite surprise.', 84),
      ('La musique de film, héroïne invisible', 'Comment une bande originale change complètement une scène.', 71),
      ('Remakes : hommage ou paresse ?', 'Nos remakes préférés, et ceux qu’on aimerait oublier.', 77),
      ('Spécial courts-métrages', 'Cinq courts-métrages qui en disent plus que bien des longs.', 63),
    ],
  ),
  Show(
    slug: 'orbite-basse',
    title: 'Orbite Basse',
    author: 'Léa Fontaine',
    description:
        'Sciences et espace racontés simplement : planètes, fusées, et les grandes questions qui nous dépassent.',
    genre: '1533',
    category: 'Sciences',
    everyDays: 10,
    firstHoursAgo: 30,
    episodes: [
      ('Vivre sur la Lune : le vrai défi', 'Radiations, poussière et nuits de deux semaines : ce qui attend les premiers habitants.', 36),
      ('Les exoplanètes en 30 minutes', 'Comment on trouve des mondes à des années-lumière, et ce qu’on y cherche.', 31),
      ('Le Soleil, cette étoile banale', 'Éruptions, aurores et cycle de onze ans.', 28),
      ('Pourquoi le ciel est noir la nuit', 'Un paradoxe vieux de plusieurs siècles, enfin expliqué.', 24),
    ],
  ),
  Show(
    slug: 'mille-ans',
    title: 'Mille Ans en 20 Minutes',
    author: 'Paul-Henri Laroche',
    description: 'Une période de l’histoire, vingt minutes, zéro date à apprendre par cœur.',
    genre: '1487',
    category: 'Histoire',
    everyDays: 6,
    firstHoursAgo: 46,
    episodes: [
      ('Les routes de la soie', 'Mille ans d’échanges entre l’Orient et l’Occident, des caravanes aux comptoirs.', 22),
      ('L’imprimerie change tout', 'Comment une machine a bouleversé la religion, la science et la politique.', 21),
      ('La vie dans un château fort', 'Loin des légendes : le quotidien, le froid et l’ennui.', 19),
      ('Les grandes expéditions polaires', 'Courage, erreurs fatales et records.', 23),
    ],
  ),
  Show(
    slug: 'rire-en-coin',
    title: 'Rire en Coin',
    author: 'Nora & Sam',
    description: 'Les petites absurdités du quotidien, vues par deux observateurs de mauvaise foi.',
    genre: '1303',
    category: 'Humour',
    everyDays: 3,
    firstHoursAgo: 70,
    episodes: [
      ('Le groupe WhatsApp de l’immeuble', 'Chroniques d’une guerre froide autour d’un local à vélos.', 27),
      ('Les réunions qui auraient pu être un mail', 'Notre classement officiel.', 25),
      ('Faire ses courses un samedi', 'Survivre au rayon fromage.', 23),
    ],
  ),
  Show(
    slug: 'partie-rapide',
    title: 'Partie Rapide',
    author: 'Team Partie Rapide',
    description: 'Jeux vidéo indés et gros titres : nos coups de cœur, nos déceptions et vos questions.',
    genre: '1502',
    category: 'Jeux vidéo',
    everyDays: 7,
    firstHoursAgo: 52,
    episodes: [
      ('Les jeux cosy, vraiment reposants ?', 'Fermes, cafés et îles paisibles : pourquoi on y passe des centaines d’heures.', 58),
      ('Speedrun : l’art de casser un jeu', 'Glitches, routes et records du monde.', 49),
      ('Nos indés de l’année', 'Dix petits jeux qui méritent votre attention.', 66),
    ],
  ),
  Show(
    slug: 'voix-de-quartier',
    title: 'Voix de Quartier',
    author: 'Radio Associative du Canal',
    description: 'Des rencontres avec celles et ceux qui font vivre nos quartiers.',
    genre: '1324',
    category: 'Société & culture',
    everyDays: 14,
    firstHoursAgo: 100,
    episodes: [
      ('La boulangère qui ouvre à 4 h', 'Une nuit dans le fournil.', 33),
      ('Le club d’échecs du square', 'Trente ans de parties, de rivalités et d’amitiés.', 29),
      ('Les jardins partagés', 'Cultiver des tomates et du lien social.', 31),
    ],
  ),
  Show(
    slug: 'hors-champs-club',
    title: 'Hors-Champs Club',
    author: 'Collectif Hors-Champs',
    description: 'Les épisodes bonus réservés aux membres Patreon des Hors-Champs.',
    genre: '1309',
    category: 'Cinéma & séries',
    everyDays: 9,
    firstHoursAgo: 28,
    premium: true,
    episodes: [
      ('Bonus · Nos pires films préférés', 'Le plaisir coupable assumé, en version longue et sans coupe.', 74),
      ('Bonus · Questions des membres', 'Vous avez demandé, on répond (même aux questions gênantes).', 56),
      ('Bonus · Le making-of du podcast', 'Micros, montage et fous rires coupés au montage.', 41),
    ],
  ),
  Show(
    slug: 'monde-en-bref',
    title: 'Le Monde en Bref',
    author: 'Rédaction En Bref',
    description: 'L’essentiel de l’actualité internationale en quinze minutes, chaque matin.',
    genre: '1489',
    category: 'Actualités',
    everyDays: 1,
    firstHoursAgo: 8,
    subscribed: false,
    episodes: [
      ('Le point du matin', 'Les trois sujets qui comptent aujourd’hui.', 15),
      ('Le point du matin', 'Climat, économie et diplomatie.', 14),
    ],
  ),
  Show(
    slug: 'histoires-du-soir',
    title: 'Histoires du Soir',
    author: 'Mamie Jo',
    description: 'Des contes doux pour s’endormir, à écouter en famille.',
    genre: '1305',
    category: 'Enfants & famille',
    everyDays: 2,
    firstHoursAgo: 12,
    subscribed: false,
    episodes: [
      ('Le renard qui comptait les étoiles', 'Une histoire de nuit et de patience.', 12),
      ('La baleine et le phare', 'Une amitié au bord de la mer.', 11),
    ],
  ),
  Show(
    slug: 'strategie-cafe',
    title: 'Stratégie & Café',
    author: 'Claire Dumas',
    description: 'Entrepreneuriat sans bullshit : des fondateurs racontent leurs vrais chiffres.',
    genre: '1321',
    category: 'Business',
    everyDays: 7,
    firstHoursAgo: 60,
    subscribed: false,
    episodes: [
      ('Lancer sans lever de fonds', 'Rentable dès la première année : c’est possible.', 45),
      ('Fixer ses prix', 'Pourquoi on est presque toujours trop bon marché.', 39),
    ],
  ),
  Show(
    slug: 'cuisine-lente',
    title: 'Cuisine Lente',
    author: 'Marc & Aya',
    description: 'Produits de saison, recettes qui prennent leur temps et histoires de producteurs.',
    genre: '1512',
    category: 'Santé & bien-être',
    everyDays: 7,
    firstHoursAgo: 80,
    subscribed: false,
    episodes: [
      ('Le pain au levain, pas à pas', 'Nourrir son levain sans stress.', 34),
      ('Les courges d’automne', 'Dix façons de ne plus les gaspiller.', 29),
    ],
  ),
];

class Catalog {
  Catalog() {
    final now = DateTime.now().toUtc();
    for (final s in shows) {
      final eps = <Episode>[];
      for (final (i, (title, summary, minutes)) in s.episodes.indexed) {
        final guid = '${s.slug}-${s.episodes.length - i}';
        final id = Episode.idFor(s.id, guid);
        eps.add(Episode(
          id: id,
          podcastId: s.id,
          guid: guid,
          title: title,
          summary: summary,
          description: _description(summary, minutes),
          publishedAt: now.subtract(Duration(hours: s.firstHoursAgo + i * s.everyDays * 24)),
          duration: Duration(minutes: minutes),
          number: s.episodes.length - i,
          premium: s.premium,
          variants: [
            MediaVariant(
              url: '$base/audio/${minutes * 60}.wav',
              mimeType: 'audio/wav',
              isDefault: true,
            ),
          ],
        ));
      }
      final podcast = Podcast(
        id: s.id,
        feedUrl: s.premium ? '' : s.feedUrl,
        title: s.title,
        author: s.author,
        description: s.description,
        imageUrl: '$base/covers/${s.slug}.jpg',
        language: 'fr',
        categories: [s.category],
        source: s.premium ? PodcastSource.patreon : PodcastSource.rss,
        lastEpisodeAt: eps.first.publishedAt,
        episodeCount: eps.length,
      );
      podcasts[s.id] = podcast;
      episodes[s.id] = eps;
      for (final e in eps) {
        byEpisodeId[e.id] = FeedItem(episode: e, podcast: podcast);
      }
      if (s.subscribed) subscribed.add(s.id);
      genres[s.id] = s.genre;
      slugs[s.slug] = s.id;
    }
    _seedStates(now);
  }

  final podcasts = <String, Podcast>{};
  final episodes = <String, List<Episode>>{};
  final byEpisodeId = <String, FeedItem>{};
  final genres = <String, String>{};
  final slugs = <String, String>{};
  final subscribed = <String>{};

  /// Episode states with the instant the server received them.
  final states = <String, (EpisodeState, DateTime)>{};

  Episode ep(String slug, int index) => episodes[slugs[slug]]![index];

  void _seedStates(DateTime now) {
    void put(String slug, int i, {int minutes = 0, bool played = false, bool liked = false, int hoursAgo = 1}) {
      final e = ep(slug, i);
      states[e.id] = (
        EpisodeState(
          episodeId: e.id,
          podcastId: e.podcastId,
          position: Duration(minutes: minutes),
          played: played,
          liked: liked,
          updatedAt: now.subtract(Duration(hours: hoursAgo)),
        ),
        now,
      );
    }

    // "Reprendre l'écoute".
    put('hors-champs', 0, minutes: 41, hoursAgo: 2);
    put('cafe-code', 1, minutes: 18, hoursAgo: 20, liked: true);
    put('orbite-basse', 0, minutes: 9, hoursAgo: 30);
    // Liked and already played.
    put('mille-ans', 0, played: true, liked: true, hoursAgo: 40);
    put('partie-rapide', 1, played: true, liked: true, hoursAgo: 60);
    put('voix-de-quartier', 0, played: true, liked: true, hoursAgo: 90);
    put('hors-champs-club', 0, minutes: 74, played: true, liked: true, hoursAgo: 26);
    put('cafe-code', 2, played: true, hoursAgo: 150);
    put('rire-en-coin', 1, played: true, hoursAgo: 120);
  }

  String _description(String summary, int minutes) {
    final mid = minutes ~/ 2;
    return '<p>$summary</p>'
        '<p><b>Au programme</b></p>'
        '<ul>'
        '<li>00:00 Introduction</li>'
        '<li>${_clock(minutes ~/ 6)} Le sujet du jour</li>'
        '<li>${_clock(mid)} Vos questions</li>'
        '<li>${_clock(minutes - 4)} Les recommandations</li>'
        '</ul>'
        '<p>Un podcast fictif créé pour la démo de BetterCast. '
        'Retrouvez-nous sur <a href="https://example.com">example.com</a>.</p>';
  }

  String _clock(int m) => '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
}
