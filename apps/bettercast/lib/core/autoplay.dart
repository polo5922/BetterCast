import 'package:bettercast_core/bettercast_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers.dart';

/// Podcasts that carry on with their next episode when one ends (off by
/// default). Stored on the device, keyed `autoplay:<podcastId>`.
class Autoplay extends Notifier<Set<String>> {
  static const _prefix = 'autoplay:';

  @override
  Set<String> build() => {
        for (final key in ref.read(localDbProvider).kvWithPrefix(_prefix).keys)
          key.substring(_prefix.length),
      };

  void set(String podcastId, bool on) {
    ref.read(localDbProvider).setKv('$_prefix$podcastId', on ? '1' : null);
    state = on ? {...state, podcastId} : ({...state}..remove(podcastId));
  }
}

final autoplayProvider = NotifierProvider<Autoplay, Set<String>>(Autoplay.new);

/// The episode to play after [current]: the closest one published after it
/// that [accept] allows. Null once the latest episode is reached.
///
/// [newestFirst] may miss [current] (e.g. downloads only): publication dates
/// are then used to find its place.
Episode? nextEpisode(
  List<Episode> newestFirst,
  Episode current,
  bool Function(Episode) accept,
) {
  var i = newestFirst.indexWhere((e) => e.id == current.id);
  if (i < 0) {
    final date = current.publishedAt;
    if (date == null) return null;
    i = newestFirst.indexWhere((e) => !(e.publishedAt?.isAfter(date) ?? false));
    if (i < 0) i = newestFirst.length;
  }
  for (i--; i >= 0; i--) {
    if (accept(newestFirst[i])) return newestFirst[i];
  }
  return null;
}
