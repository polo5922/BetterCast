import 'dart:async';
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:bettercast_core/bettercast_core.dart';

import '../core/artwork_cache.dart';
import 'player_controller.dart';

/// Content shown in Android Auto's browse tree.
abstract class MediaLibrary {
  Future<List<FeedItem>> newReleases();
  Future<List<FeedItem>> inProgress();
  Future<List<FeedItem>> liked();
  Future<List<FeedItem>> downloaded();
  Future<List<Podcast>> subscriptions();
  Future<List<FeedItem>> podcastEpisodes(String podcastId);
  Future<List<SearchResult>> search(String query);

  /// Listening progress, for the car's progress bars.
  EpisodeState? state(String episodeId);
}

/// Android Auto browse hints (androidx.media.utils.MediaConstants).
abstract final class _Car {
  static const contentStyleSupported = 'android.media.browse.CONTENT_STYLE_SUPPORTED';
  static const browsableHint = 'android.media.browse.CONTENT_STYLE_BROWSABLE_HINT';
  static const playableHint = 'android.media.browse.CONTENT_STYLE_PLAYABLE_HINT';
  static const singleItemHint = 'android.media.browse.CONTENT_STYLE_SINGLE_ITEM_HINT';
  static const groupTitle = 'android.media.browse.CONTENT_STYLE_GROUP_TITLE_HINT';
  static const searchSupported = 'android.media.browse.SEARCH_SUPPORTED';
  static const completionStatus = 'android.media.extra.PLAYBACK_STATUS';
  static const completionPercentage = 'androidx.media.MediaItem.Extras.COMPLETION_PERCENTAGE';
  static const list = 1;
  static const grid = 2;
  static const notPlayed = 0;
  static const partiallyPlayed = 1;
  static const fullyPlayed = 2;

  /// Passed to the browse root: subscriptions show as big tiles,
  /// episodes as lists.
  static const rootExtras = <String, dynamic>{
    contentStyleSupported: true,
    browsableHint: grid,
    playableHint: list,
    searchSupported: true,
  };
}

/// See [_Car.rootExtras].
const carBrowseRootExtras = _Car.rootExtras;

/// Bridges [PlayerController] to Android's MediaSession / MediaBrowserService
/// (notification, lock screen, Bluetooth buttons and Android Auto).
class BetterCastAudioHandler extends BaseAudioHandler with QueueHandler {
  BetterCastAudioHandler(this.controller, this.library) {
    controller.addListener(_sync);
    _posSub = controller.positionStream.listen((_) => _throttledSync());
    _sync();
    unawaited(_initAudioSession());
  }

  bool _resumeAfterInterruption = false;

  /// Audio focus: without it Android (and Android Auto) keep treating the
  /// previous media app as the active one and don't route our audio.
  Future<void> _initAudioSession() async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.speech());
    controller.onBeforePlay = () => session.setActive(true);
    session.interruptionEventStream.listen((e) {
      if (e.begin) {
        // Phone call, navigation prompt, another app playing...
        // Spoken content pauses instead of ducking.
        if (controller.playing) {
          _resumeAfterInterruption = e.type != AudioInterruptionType.unknown;
          unawaited(controller.pause());
        }
      } else {
        if (_resumeAfterInterruption && e.type != AudioInterruptionType.unknown) {
          unawaited(controller.resume());
        }
        _resumeAfterInterruption = false;
      }
    });
    // Headphones unplugged / Bluetooth or car disconnected.
    session.becomingNoisyEventStream.listen((_) => unawaited(controller.pause()));
  }

  final PlayerController controller;
  final MediaLibrary library;
  late final StreamSubscription<Duration> _posSub;
  DateTime _lastSync = DateTime(0);
  final _known = <String, FeedItem>{};

  static const _home = 'home';
  static const _subs = 'subs';
  static const _liked = 'liked';
  static const _downloads = 'downloads';
  static const _podcastPrefix = 'podcast:';
  static const _episodePrefix = 'episode:';

  // ---- state -> MediaSession ----

  void _throttledSync() {
    final now = DateTime.now();
    if (now.difference(_lastSync) > const Duration(seconds: 1)) _sync();
  }

  void _sync() {
    _lastSync = DateTime.now();
    final item = controller.current;
    if (item != null) {
      final m = _toMediaItem(item, duration: controller.duration, local: true);
      // MediaItem equality only looks at the id: also republish when the
      // real duration arrives, or the car shows no progress bar.
      final prev = mediaItem.value;
      if (prev != m || prev?.duration != m.duration || prev?.artUri != m.artUri) {
        mediaItem.add(m);
      }
    }
    queue.add([for (final q in controller.queue) _toMediaItem(q)]);
    // Android 13+ builds the media card from these: play/pause, then the
    // custom actions in order (-15 s, +30 s, speed, next episode).
    playbackState.add(PlaybackState(
      controls: [
        _rewindControl,
        if (controller.playing) MediaControl.pause else MediaControl.play,
        _forwardControl,
        MediaControl.custom(
          androidIcon: 'drawable/ic_speed',
          label: 'Vitesse ${_rateLabel(controller.rate)}',
          name: _speedAction,
        ),
        if (controller.queue.isNotEmpty)
          MediaControl.custom(
            androidIcon: 'drawable/audio_service_skip_next',
            label: 'Épisode suivant',
            name: _nextAction,
          ),
      ],
      systemActions: const {
        MediaAction.seek,
        MediaAction.seekForward,
        MediaAction.seekBackward,
        MediaAction.playPause,
        MediaAction.setSpeed,
      },
      androidCompactActionIndices: const [0, 1, 2],
      processingState: item == null
          ? AudioProcessingState.idle
          : controller.loading
              ? AudioProcessingState.loading
              : controller.buffering
              ? AudioProcessingState.buffering
              : AudioProcessingState.ready,
      // While a stream opens, report the intent to play so Android Auto
      // shows the episode as starting rather than failing to load.
      playing: controller.playing || controller.loading,
      updatePosition: controller.position,
      speed: controller.rate,
      queueIndex: item == null ? null : 0,
    ));
  }

  static const _rewindAction = 'rewind15';
  static const _forwardAction = 'forward30';
  static const _speedAction = 'speed';
  static const _nextAction = 'nextEpisode';
  static const _rates = [1.0, 1.25, 1.5, 2.0];

  static final _rewindControl = MediaControl.custom(
    androidIcon: 'drawable/ic_replay_15',
    label: 'Reculer de 15 s',
    name: _rewindAction,
  );
  static final _forwardControl = MediaControl.custom(
    androidIcon: 'drawable/ic_forward_30',
    label: 'Avancer de 30 s',
    name: _forwardAction,
  );

  static String _rateLabel(double r) =>
      '${r.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '').replaceAll('.', ',')}x';

  /// [local]: use the cover saved on the device (current item only:
  /// Android Auto cannot read the app's private files for browse items,
  /// but the notification and car player get the decoded bitmap).
  MediaItem _toMediaItem(
    FeedItem item, {
    Duration? duration,
    bool local = false,
    String? group,
    bool tile = false,
  }) {
    _known[item.episode.id] = item;
    final art = item.episode.imageUrl ?? item.podcast.imageUrl;
    final file = local ? ArtworkCache.fileFor(art) : null;
    return MediaItem(
      id: '$_episodePrefix${item.episode.id}',
      title: item.episode.title,
      album: item.podcast.title,
      artist: item.podcast.author ?? item.podcast.title,
      duration: duration ?? item.episode.duration,
      artUri: file != null ? Uri.file(file.path) : (art == null ? null : Uri.tryParse(art)),
      playable: true,
      extras: {
        'podcastId': item.podcast.id,
        ..._progressExtras(item.episode),
        _Car.groupTitle: ?group,
        if (tile) _Car.singleItemHint: _Car.grid,
      },
    );
  }

  Map<String, dynamic> _progressExtras(Episode e) {
    final st = library.state(e.id);
    if (st == null) return const {_Car.completionStatus: _Car.notPlayed};
    if (st.played) return const {_Car.completionStatus: _Car.fullyPlayed};
    final total = e.duration?.inMilliseconds ?? 0;
    if (st.position <= Duration.zero) return const {_Car.completionStatus: _Car.notPlayed};
    return {
      _Car.completionStatus: _Car.partiallyPlayed,
      if (total > 0)
        _Car.completionPercentage: (st.position.inMilliseconds / total).clamp(0.0, 1.0).toDouble(),
    };
  }

  /// Tab icon for the car's app bar: a vector drawable from res/drawable
  /// (ic_tab_*), which the car tints to its own theme.
  static String? _tabIcon(String name) =>
      _packageName == null ? null : 'android.resource://$_packageName/drawable/ic_tab_$name';

  /// Application id, read from the process name so the `.demo` build works
  /// too (the service may run without an activity, so no method channel).
  static final String? _packageName = () {
    try {
      final name = File('/proc/self/cmdline').readAsStringSync().split('\u0000').first.trim();
      return name.isEmpty ? null : name.split(':').first;
    } catch (_) {
      return null;
    }
  }();

  MediaItem _folder(String id, String title, {String? art}) => MediaItem(
        id: id,
        title: title,
        playable: false,
        artUri: art == null ? null : Uri.tryParse(art),
      );

  // ---- transport controls ----

  /// Car / Bluetooth play button with nothing loaded: resume the most
  /// recent episode, like other podcast apps do.
  @override
  Future<void> play() async {
    if (controller.current == null) return _playLast(autoplay: true);
    await controller.resume();
  }

  /// Android Auto asks this when it connects: load the last episode,
  /// paused, so the car shows it right away.
  @override
  Future<void> prepare() async {
    if (controller.current == null) await _playLast(autoplay: false);
  }

  Future<void> _playLast({required bool autoplay}) async {
    var items = await library.inProgress();
    if (items.isEmpty) items = await library.newReleases();
    if (items.isEmpty) return;
    final item = items.first;
    _toMediaItem(item);
    await controller.play(item, kind: _audioFirst(item), autoplay: autoplay);
  }
  @override
  Future<void> pause() => controller.pause();
  @override
  Future<void> stop() async {
    await controller.stop();
    await super.stop();
  }

  @override
  Future<void> seek(Duration position) => controller.seek(position);
  @override
  Future<void> fastForward() => controller.skip(const Duration(seconds: 30));
  @override
  Future<void> rewind() => controller.skip(const Duration(seconds: -15));

  /// Steering wheel / headset "next" and "previous": podcast-style jumps.
  @override
  Future<void> skipToNext() => fastForward();
  @override
  Future<void> skipToPrevious() => rewind();

  @override
  Future<dynamic> customAction(String name, [Map<String, dynamic>? extras]) async {
    switch (name) {
      case _rewindAction:
        return rewind();
      case _forwardAction:
        return fastForward();
      case _speedAction:
        final i = _rates.indexWhere((r) => (r - controller.rate).abs() < 0.01);
        return controller.setRate(_rates[(i + 1) % _rates.length]);
      case _nextAction:
        return controller.skipToNext();
    }
    return super.customAction(name, extras);
  }
  @override
  Future<void> setSpeed(double speed) => controller.setRate(speed);

  @override
  Future<void> onTaskRemoved() => controller.pause();

  // ---- Android Auto browse tree ----

  @override
  Future<List<MediaItem>> getChildren(String parentMediaId,
      [Map<String, dynamic>? options]) async {
    // Car screens never show video: make sure we decode audio only.
    unawaited(controller.setBackgroundMode(true));
    switch (parentMediaId) {
      case AudioService.browsableRootId:
        // Android Auto shows the first 4 root folders as tabs.
        return [
          _folder(_home, 'Accueil', art: _tabIcon('home')),
          _folder(_subs, 'Abonnements', art: _tabIcon('subscriptions')),
          _folder(_liked, 'Likés', art: _tabIcon('liked')),
          _folder(_downloads, 'Téléchargés', art: _tabIcon('downloads')),
        ];
      case AudioService.recentRootId:
        final items = await library.inProgress();
        return [for (final i in items.take(10)) _toMediaItem(i)];
      case _home:
        return _homeItems();
      case _liked:
        return [for (final i in await library.liked()) _toMediaItem(i)];
      case _downloads:
        return [for (final i in await library.downloaded()) _toMediaItem(i)];
      case _subs:
        return [
          for (final p in await library.subscriptions())
            _folder('$_podcastPrefix${p.id}', p.title, art: p.imageUrl),
        ];
    }
    if (parentMediaId.startsWith(_podcastPrefix)) {
      final items = await library.podcastEpisodes(parentMediaId.substring(_podcastPrefix.length));
      return [for (final i in items.take(100)) _toMediaItem(i)];
    }
    return const [];
  }

  /// "Reprendre": big tiles for what is being listened to (the current
  /// episode first), then the latest episodes as a list.
  Future<List<MediaItem>> _homeItems() async {
    final current = controller.current;
    final resume = <FeedItem>[
      ?current,
      for (final i in await library.inProgress())
        if (i.episode.id != current?.episode.id) i,
    ].take(6);
    final resumeIds = {for (final i in resume) i.episode.id};
    final news = (await library.newReleases())
        .where((i) => !resumeIds.contains(i.episode.id))
        .take(40);
    return [
      for (final i in resume) _toMediaItem(i, group: 'Reprendre', tile: true),
      for (final i in news) _toMediaItem(i, group: 'Nouveautés'),
    ];
  }

  @override
  Future<MediaItem?> getMediaItem(String mediaId) async {
    final item = _known[mediaId.replaceFirst(_episodePrefix, '')];
    return item == null ? null : _toMediaItem(item);
  }

  @override
  Future<void> playFromMediaId(String mediaId, [Map<String, dynamic>? extras]) async {
    final id = mediaId.replaceFirst(_episodePrefix, '');
    var item = _known[id];
    if (item == null) {
      // Not browsed in this process yet (e.g. "recent" card after a restart).
      final candidates = [...await library.inProgress(), ...await library.newReleases()];
      item = candidates.where((i) => i.episode.id == id).firstOrNull;
    }
    if (item == null) {
      playbackState.add(playbackState.value.copyWith(
        processingState: AudioProcessingState.error,
        errorMessage: 'Épisode introuvable',
      ));
      return;
    }
    _known[id] = item;
    await controller.play(item, kind: _audioFirst(item));
  }

  MediaKind? _audioFirst(FeedItem item) => item.episode.hasAudio ? MediaKind.audio : null;

  @override
  Future<List<MediaItem>> search(String query, [Map<String, dynamic>? extras]) async {
    final results = await library.search(query);
    return [
      for (final r in results.take(20))
        _folder('$_podcastPrefix${r.podcastId}', r.title, art: r.imageUrl),
    ];
  }

  /// "Ok Google, play `podcast` on BetterCast".
  @override
  Future<void> playFromSearch(String query, [Map<String, dynamic>? extras]) async {
    var items = <FeedItem>[];
    if (query.trim().isEmpty) {
      items = [...await library.inProgress()];
      if (items.isEmpty) items = [...await library.newReleases()];
    } else {
      final subs = await library.subscriptions();
      final q = query.toLowerCase();
      final match = subs.where((p) => p.title.toLowerCase().contains(q)).firstOrNull;
      items = match == null ? [] : await library.podcastEpisodes(match.id);
    }
    if (items.isNotEmpty) {
      _toMediaItem(items.first);
      await controller.play(items.first, kind: _audioFirst(items.first));
    }
  }

  Future<void> dispose() async {
    controller.removeListener(_sync);
    await _posSub.cancel();
  }
}
