import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import 'package:logging/logging.dart';
import 'package:postgres/postgres.dart';

final _log = Logger('artwork');

/// Small JPEG versions of episode artwork, for push notifications: FCM
/// drops images over 1 MB, and feeds often ship 3000 px covers of several MB.
///
/// Images are looked up by episode id, so the route only ever fetches URLs
/// that come from the feeds already stored, never one given by the caller.
class ArtworkService {
  ArtworkService(this._db, {required this._userAgent, http.Client? client})
      : _client = client ?? http.Client();

  final Pool _db;
  final String _userAgent;
  final http.Client _client;

  static const size = 512;
  static const _maxDownload = 20 * 1024 * 1024;
  static const _cacheEntries = 200;

  final _cache = <String, Uint8List>{}; // insertion-ordered: LRU
  final _pending = <String, Future<Uint8List?>>{};

  /// The thumbnail of [episodeId], or null when it has no usable artwork.
  Future<Uint8List?> episodeThumbnail(String episodeId) {
    final hit = _cache.remove(episodeId);
    if (hit != null) {
      _cache[episodeId] = hit; // most recently used last
      return Future.value(hit);
    }
    return _pending[episodeId] ??=
        _load(episodeId).whenComplete(() {
      _pending.remove(episodeId); // a block body: returning the removed future would await itself
    });
  }

  Future<Uint8List?> _load(String episodeId) async {
    final rows = await _db.execute(
      Sql.named("SELECT coalesce(nullif(e.data->>'imageUrl', ''), p.data->>'imageUrl') "
          'FROM episodes e JOIN podcasts p ON p.id = e.podcast_id WHERE e.id = @id'),
      parameters: {'id': episodeId},
    );
    final url = rows.isEmpty ? null : rows.first[0] as String?;
    final uri = url == null ? null : Uri.tryParse(url);
    if (uri == null || !(uri.isScheme('http') || uri.isScheme('https'))) return null;
    try {
      final bytes = await _download(uri);
      if (bytes == null) return null;
      final jpg = await Isolate.run(() => _shrink(bytes));
      if (jpg == null) return null;
      _cache[episodeId] = jpg;
      while (_cache.length > _cacheEntries) {
        _cache.remove(_cache.keys.first);
      }
      return jpg;
    } catch (e) {
      _log.warning('Artwork of $episodeId failed: $e');
      return null;
    }
  }

  Future<Uint8List?> _download(Uri uri) async {
    final req = http.Request('GET', uri)..headers['user-agent'] = _userAgent;
    final res = await _client.send(req).timeout(const Duration(seconds: 20));
    if (res.statusCode != 200) {
      await res.stream.drain<void>();
      return null;
    }
    final out = BytesBuilder(copy: false);
    await for (final chunk in res.stream.timeout(const Duration(seconds: 30))) {
      out.add(chunk);
      if (out.length > _maxDownload) return null;
    }
    return out.takeBytes();
  }

  void close() => _client.close();
}

Uint8List? _shrink(Uint8List bytes) {
  final image = img.decodeImage(bytes);
  if (image == null) return null;
  final small = image.width > ArtworkService.size || image.height > ArtworkService.size
      ? img.copyResize(image,
          width: image.width >= image.height ? ArtworkService.size : null,
          height: image.height > image.width ? ArtworkService.size : null,
          interpolation: img.Interpolation.average)
      : image;
  return img.encodeJpg(small, quality: 85);
}
