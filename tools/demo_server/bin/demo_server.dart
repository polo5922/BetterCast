/// Fake BetterCast API: fictional podcasts kept in memory, no database.
///
///   cd tools/demo_server && dart run bin/demo_server.dart [--port 8787]
///
/// Any email and password are accepted. Used for screenshots and demos.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:bettercast_core/bettercast_core.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:shelf_router/shelf_router.dart';

import 'package:bettercast_demo_server/catalog.dart';

final catalog = Catalog();
final covers = Directory.fromUri(Platform.script.resolve('../assets/covers/'));

const user = UserProfile(
  id: '00000000-0000-4000-8000-000000000001',
  email: 'alex@demo.bettercast.app',
  displayName: 'Alex',
  patreonConnected: true,
);

Future<void> main(List<String> args) async {
  final i = args.indexOf('--port');
  final port = i >= 0 ? int.parse(args[i + 1]) : 8787;
  final handler = const Pipeline().addMiddleware(_log).addHandler(_router().call);
  final server = await io.serve(handler, InternetAddress.anyIPv4, port);
  stdout.writeln('BetterCast demo server on http://localhost:${server.port} '
      '(Android emulator: http://10.0.2.2:${server.port})');
}

Middleware get _log => (inner) => (req) async {
      final res = await inner(req);
      if (!req.url.path.startsWith('audio') && !req.url.path.startsWith('covers')) {
        stdout.writeln('${res.statusCode} ${req.method} /${req.url}');
      }
      return res;
    };

/// JSON response where [base] placeholders become the request origin.
Response json(Request req, Object? body, {int status = 200}) {
  final origin = req.requestedUri.origin;
  return Response(status,
      body: jsonEncode(body).replaceAll(base, origin),
      headers: {'content-type': 'application/json; charset=utf-8'});
}

Response error(Request req, int status, String code) =>
    json(req, ApiError(code, code).toJson(), status: status);

AuthTokens tokens() => AuthTokens(
      accessToken: 'demo-access',
      refreshToken: 'demo-refresh',
      expiresAt: DateTime.now().toUtc().add(const Duration(days: 30)),
    );

List<FeedItem> feed() => [
      for (final id in catalog.subscribed)
        for (final e in catalog.episodes[id]!) FeedItem(episode: e, podcast: catalog.podcasts[id]!),
    ]..sort((a, b) => b.episode.publishedAt!.compareTo(a.episode.publishedAt!));

SearchResult result(Podcast p) => SearchResult(
      feedUrl: p.feedUrl,
      title: p.title,
      author: p.author,
      imageUrl: p.imageUrl,
      description: p.description,
      episodeCount: p.episodeCount,
    );

Object detail(String id) => PodcastDetail(
      podcast: catalog.podcasts[id]!,
      episodes: catalog.episodes[id]!,
      subscribed: catalog.subscribed.contains(id),
    ).toJson();

String _fold(String s) => s
    .toLowerCase()
    .replaceAll(RegExp('[éèêë]'), 'e')
    .replaceAll(RegExp('[àâä]'), 'a')
    .replaceAll(RegExp('[îï]'), 'i')
    .replaceAll(RegExp('[ôö]'), 'o')
    .replaceAll(RegExp('[ûüù]'), 'u');

Router _router() => Router()
  ..get('/health', (Request r) => json(r, {'ok': true}))
  ..post('/auth/login', (Request r) => json(r, AuthResponse(user: user, tokens: tokens()).toJson()))
  ..post('/auth/register',
      (Request r) => json(r, AuthResponse(user: user, tokens: tokens()).toJson(), status: 201))
  ..post('/auth/refresh', (Request r) => json(r, tokens().toJson()))
  ..post('/auth/logout', (Request r) => Response(204))
  ..get('/me', (Request r) => json(r, user.toJson()))
  ..get('/search', (Request r) {
    final q = _fold(r.url.queryParameters['q'] ?? '');
    if (q.trim().length < 2) return json(r, []);
    return json(r, [
      for (final p in catalog.podcasts.values)
        if (p.feedUrl.isNotEmpty &&
            _fold('${p.title} ${p.author} ${p.description} ${p.categories.join(' ')}').contains(q))
          result(p).toJson(),
    ]);
  })
  ..get('/discover/trending', (Request r) {
    final genre = r.url.queryParameters['genre'];
    final list = catalog.podcasts.values.where((p) => p.feedUrl.isNotEmpty).toList();
    if (genre != null) list.retainWhere((p) => catalog.genres[p.id] == genre);
    return json(r, [for (final p in list) result(p).toJson()]);
  })
  ..post('/podcasts/lookup', (Request r) async {
    final url = (jsonDecode(await r.readAsString()) as Map)['feedUrl'] as String;
    final id = Podcast.idFor(url);
    return catalog.podcasts.containsKey(id) ? json(r, detail(id)) : error(r, 404, 'not_found');
  })
  ..post('/podcasts/private', (Request r) => error(r, 422, 'invalid_feed'))
  ..get('/podcasts/<id>', (Request r, String id) =>
      catalog.podcasts.containsKey(id) ? json(r, detail(id)) : error(r, 404, 'not_found'))
  ..get('/podcasts/<id>/episodes', (Request r, String id) {
    final q = r.url.queryParameters;
    final offset = int.tryParse(q['offset'] ?? '') ?? 0;
    final limit = int.tryParse(q['limit'] ?? '') ?? 50;
    final eps = catalog.episodes[id] ?? const <Episode>[];
    return json(r, [for (final e in eps.skip(offset).take(limit)) e.toJson()]);
  })
  ..get('/subscriptions', (Request r) => json(r, [
        for (final id in catalog.subscribed)
          Subscription(
            podcast: catalog.podcasts[id]!,
            subscribedAt: DateTime.now().toUtc().subtract(const Duration(days: 60)),
          ).toJson(),
      ]))
  ..post('/subscriptions', (Request r) async {
    final id = (jsonDecode(await r.readAsString()) as Map)['podcastId'] as String;
    catalog.subscribed.add(id);
    return Response(204);
  })
  ..patch('/subscriptions/<id>', (Request r, String id) => Response(204))
  ..delete('/subscriptions/<id>', (Request r, String id) {
    catalog.subscribed.remove(id);
    return Response(204);
  })
  ..post('/subscriptions/import-opml',
      (Request r) => json(r, {'imported': 0, 'failed': <String>[]}))
  ..get('/subscriptions/export-opml', (Request r) => Response.ok(
      '<?xml version="1.0"?><opml version="2.0"><head><title>BetterCast</title></head><body>'
      '${[for (final id in catalog.subscribed) catalog.podcasts[id]!].where((p) => p.feedUrl.isNotEmpty).map((p) => '<outline type="rss" text="${p.title}" xmlUrl="${p.feedUrl}"/>').join()}'
      '</body></opml>',
      headers: {'content-type': 'text/x-opml'}))
  ..get('/feed/new', (Request r) {
    final q = r.url.queryParameters;
    final before = parseDate(q['before']);
    final limit = int.tryParse(q['limit'] ?? '') ?? 50;
    return json(r, [
      for (final f in feed()
          .where((f) => before == null || f.episode.publishedAt!.isBefore(before))
          .take(limit))
        f.toJson(),
    ]);
  })
  ..get('/episodes', (Request r) {
    final ids = (r.url.queryParameters['ids'] ?? '').split(',');
    return json(r, [
      for (final id in ids)
        if (catalog.byEpisodeId[id] case final f?) f.toJson(),
    ]);
  })
  ..get('/episode-states', (Request r) {
    final since = parseDate(r.url.queryParameters['since']) ??
        DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    final rows = catalog.states.values.where((s) => s.$2.isAfter(since)).toList();
    final serverTime = rows.isEmpty
        ? since
        : rows.map((s) => s.$2).reduce((a, b) => a.isAfter(b) ? a : b);
    return json(r, {
      'serverTime': dateToJson(serverTime),
      'states': [for (final s in rows) s.$1.toJson()],
    });
  })
  ..put('/episode-states', (Request r) async {
    final body = jsonDecode(await r.readAsString()) as List;
    var accepted = 0;
    for (final m in body.whereType<Map>()) {
      final s = EpisodeState.fromJson(m.cast());
      final cur = catalog.states[s.episodeId];
      if (cur == null || s.updatedAt.isAfter(cur.$1.updatedAt)) {
        catalog.states[s.episodeId] = (s, DateTime.now().toUtc());
        accepted++;
      }
    }
    return json(r, {'accepted': accepted});
  })
  ..post('/devices', (Request r) => Response(204))
  ..delete('/devices/<id>', (Request r, String id) => Response(204))
  ..get('/events', (Request r) => error(r, 503, 'events_disabled'))
  ..get('/patreon/oauth/start', (Request r) => json(r, {'url': 'https://example.com/patreon-demo'}))
  ..get('/patreon/campaigns', (Request r) => json(r, campaigns()))
  ..post('/patreon/campaigns/sync', (Request r) => json(r, campaigns()))
  ..post('/patreon/campaigns/<id>/feed', (Request r, String id) => error(r, 422, 'invalid_feed'))
  ..delete('/patreon', (Request r) => Response(204))
  ..get('/covers/<file>', (Request r, String file) {
    final f = File('${covers.path}${Platform.pathSeparator}$file');
    if (file.contains('..') || !f.existsSync()) return Response.notFound(null);
    return Response.ok(f.readAsBytesSync(), headers: {
      'content-type': 'image/jpeg',
      'cache-control': 'public, max-age=86400',
    });
  })
  ..get('/audio/<file>', _audio)
  ..head('/audio/<file>', _audio);

List<Object?> campaigns() => [
      PatreonCampaign(
        id: 'camp-hors-champs',
        name: 'Les Hors-Champs',
        imageUrl: '$base/covers/hors-champs.jpg',
        tierTitle: 'Membre du Club',
        podcastId: catalog.slugs['hors-champs-club'],
      ).toJson(),
      const PatreonCampaign(
        id: 'camp-orbite',
        name: 'Orbite Basse',
        imageUrl: '$base/covers/orbite-basse.jpg',
        tierTitle: 'Astronaute',
      ).toJson(),
    ];

/// Silent 8 kHz / 8-bit mono WAV of `<seconds>.wav`, generated on the fly
/// with HTTP range support so players can seek.
Response _audio(Request r, String file) {
  final seconds = int.tryParse(file.replaceAll('.wav', ''));
  if (seconds == null || seconds <= 0 || seconds > 4 * 3600) return Response.notFound(null);
  const rate = 8000;
  final dataLen = seconds * rate;
  final total = 44 + dataLen;
  final header = ByteData(44)
    ..setUint32(0, 0x52494646) // RIFF
    ..setUint32(4, total - 8, Endian.little)
    ..setUint32(8, 0x57415645) // WAVE
    ..setUint32(12, 0x666d7420) // fmt
    ..setUint32(16, 16, Endian.little)
    ..setUint16(20, 1, Endian.little) // PCM
    ..setUint16(22, 1, Endian.little) // mono
    ..setUint32(24, rate, Endian.little)
    ..setUint32(28, rate, Endian.little)
    ..setUint16(32, 1, Endian.little)
    ..setUint16(34, 8, Endian.little)
    ..setUint32(36, 0x64617461) // data
    ..setUint32(40, dataLen, Endian.little);
  final head = header.buffer.asUint8List();

  var start = 0, end = total - 1;
  var status = 200;
  final range = RegExp(r'bytes=(\d*)-(\d*)').firstMatch(r.headers['range'] ?? '');
  if (range != null) {
    status = 206;
    if (range[1]!.isNotEmpty) start = int.parse(range[1]!);
    if (range[2]!.isNotEmpty) end = int.parse(range[2]!).clamp(0, total - 1);
    if (range[1]!.isEmpty && range[2]!.isNotEmpty) {
      start = total - int.parse(range[2]!);
      end = total - 1;
    }
    if (start >= total) {
      return Response(416, headers: {'content-range': 'bytes */$total'});
    }
  }

  Stream<List<int>> body() async* {
    var pos = start;
    if (pos < 44) {
      yield head.sublist(pos, end < 44 ? end + 1 : 44);
      pos = 44;
    }
    final chunk = Uint8List(64 * 1024)..fillRange(0, 64 * 1024, 0x80);
    while (pos <= end) {
      final n = (end - pos + 1).clamp(0, chunk.length);
      yield n == chunk.length ? chunk : chunk.sublist(0, n);
      pos += n;
    }
  }

  return Response(status,
      body: r.method == 'HEAD' ? null : body(),
      headers: {
        'content-type': 'audio/wav',
        'accept-ranges': 'bytes',
        'content-length': '${end - start + 1}',
        if (status == 206) 'content-range': 'bytes $start-$end/$total',
      });
}
