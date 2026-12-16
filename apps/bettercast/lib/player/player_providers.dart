import 'package:bettercast_core/bettercast_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../core/autoplay.dart';
import '../core/connectivity.dart';
import '../core/downloads.dart';
import '../core/providers.dart';
import 'audio_handler.dart';
import 'player_controller.dart';

class _Store implements PlaybackStore {
  _Store(this.ref);
  final Ref ref;

  @override
  Duration resumePosition(Episode e) {
    final s = ref.read(episodeStatesProvider)[e.id];
    if (s == null || s.played) return Duration.zero;
    // Rewind a little so the listener gets context back.
    final p = s.position - const Duration(seconds: 3);
    return p.isNegative ? Duration.zero : p;
  }

  @override
  void savePosition(Episode e, Duration position, Duration? duration) =>
      ref.read(episodeStatesProvider.notifier).savePosition(e, position, duration: duration);

  @override
  void markPlayed(Episode e) => ref.read(episodeStatesProvider.notifier).setPlayed(e, true);

  @override
  String? localPath(Episode e, MediaVariant v) =>
      ref.read(downloadsProvider.notifier).localPath(e.id, v.url);

  @override
  bool get online => ref.read(onlineProvider);

  @override
  bool autoplays(String podcastId) => ref.read(autoplayProvider).contains(podcastId);

  @override
  Future<FeedItem?> nextInPodcast(FeedItem item) async {
    final current = item.episode;
    bool unplayed(Episode e) => !(ref.read(episodeStatesProvider)[e.id]?.played ?? false);

    if (online) {
      try {
        // Newest first: read pages until the current episode shows up.
        const pageSize = 100;
        final api = ref.read(apiProvider);
        final episodes = <Episode>[];
        while (true) {
          final page =
              await api.episodes(current.podcastId, limit: pageSize, offset: episodes.length);
          episodes.addAll(page);
          if (page.length < pageSize || page.any((e) => e.id == current.id)) break;
        }
        final next = nextEpisode(
            episodes, current, (e) => unplayed(e) && e.defaultVariant != null);
        return next == null ? null : FeedItem(episode: next, podcast: item.podcast);
      } catch (e) {
        debugPrint('autoplay: $e'); // fall back to what is on the device
      }
    }

    final local = [
      for (final d in ref.read(downloadsProvider).values)
        if (d.isComplete && d.item.episode.podcastId == current.podcastId) d.item,
    ]..sort((a, b) => (b.episode.publishedAt ?? DateTime(0))
        .compareTo(a.episode.publishedAt ?? DateTime(0)));
    final next = nextEpisode([for (final i in local) i.episode], current, unplayed);
    return next == null ? null : local.firstWhere((i) => i.episode.id == next.id);
  }
}

final playerProvider = ChangeNotifierProvider<PlayerController>((ref) {
  return PlayerController(_Store(ref));
});

/// Data source of the Android Auto browse tree.
class AppMediaLibrary implements MediaLibrary {
  AppMediaLibrary(this.container);
  final ProviderContainer container;

  @override
  Future<List<FeedItem>> newReleases() => container.read(newReleasesProvider.future);

  @override
  Future<List<FeedItem>> inProgress() => container.read(inProgressEpisodesProvider.future);

  @override
  Future<List<FeedItem>> liked() => container.read(likedEpisodesProvider.future);

  @override
  Future<List<FeedItem>> downloaded() async => [
        for (final d in container.read(downloadsProvider).values)
          if (d.isComplete) d.item,
      ];

  @override
  Future<List<Podcast>> subscriptions() async =>
      [for (final s in await container.read(subscriptionsProvider.future)) s.podcast];

  @override
  Future<List<FeedItem>> podcastEpisodes(String podcastId) async {
    final d = await container.read(podcastDetailProvider(podcastId).future);
    return [for (final e in d.episodes) FeedItem(episode: e, podcast: d.podcast)];
  }

  @override
  EpisodeState? state(String episodeId) => container.read(episodeStatesProvider)[episodeId];

  @override
  Future<List<SearchResult>> search(String query) =>
      container.read(apiProvider).search(query);
}
