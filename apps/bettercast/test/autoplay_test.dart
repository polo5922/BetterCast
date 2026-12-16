import 'package:bettercast/core/autoplay.dart';
import 'package:bettercast/core/local_db.dart';
import 'package:bettercast/core/providers.dart';
import 'package:bettercast_core/bettercast_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Episode ep(int day) => Episode(
      id: 'e$day',
      podcastId: 'p1',
      guid: '$day',
      title: 'Episode $day',
      publishedAt: DateTime.utc(2026, 1, day));
  final list = [for (var d = 5; d >= 1; d--) ep(d)]; // newest first

  test('goes on to the episode published just after', () {
    expect(nextEpisode(list, ep(2), (_) => true)?.id, 'e3');
  });

  test('skips refused episodes', () {
    expect(nextEpisode(list, ep(2), (e) => e.id != 'e3')?.id, 'e4');
  });

  test('stops at the latest episode', () {
    expect(nextEpisode(list, ep(5), (_) => true), isNull);
    expect(nextEpisode(const [], ep(5), (_) => true), isNull);
  });

  test('uses dates when the current episode is not listed', () {
    expect(nextEpisode([ep(5), ep(4), ep(1)], ep(2), (_) => true)?.id, 'e4');
    expect(nextEpisode([ep(5), ep(4)], ep(2), (_) => true)?.id, 'e4');
    expect(nextEpisode([ep(1)], ep(2), (_) => true), isNull);
  });

  test('the setting is per podcast, off by default, and survives a restart', () {
    final db = LocalDb.inMemory();
    addTearDown(db.close);
    ProviderContainer open() {
      final c = ProviderContainer(overrides: [localDbProvider.overrideWithValue(db)]);
      addTearDown(c.dispose);
      return c;
    }

    final first = open();
    expect(first.read(autoplayProvider), isEmpty);
    first.read(autoplayProvider.notifier).set('p1', true);
    first.read(autoplayProvider.notifier).set('p2', true);
    first.read(autoplayProvider.notifier).set('p2', false);
    expect(first.read(autoplayProvider), {'p1'});
    expect(open().read(autoplayProvider), {'p1'});
  });
}
