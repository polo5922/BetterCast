import 'package:bettercast/core/updates.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('compares versions by number', () {
    expect(isNewerVersion('1.0.5', '1.0.4'), isTrue);
    expect(isNewerVersion('1.0.10', '1.0.9'), isTrue);
    expect(isNewerVersion('1.1.0', '1.0.12+3'), isTrue);
    expect(isNewerVersion('1.0.5', '1.0.5'), isFalse);
    expect(isNewerVersion('1.0.4', '1.0.5'), isFalse);
    expect(isNewerVersion('', '1.0.5'), isFalse);
  });

  Map<String, dynamic> release(
          {String? digest = 'sha256:abc', String host = 'https://github.com/polo5922/BetterCast'}) =>
      {
        'tag_name': 'v1.2.3',
        'body': '- Nouveau',
        'assets': [
          for (final n in ['BetterCast-1.2.3.apk', 'BetterCast-Setup-1.2.3.exe'])
            {
              'name': n,
              'size': 10,
              'digest': digest,
              'browser_download_url': '$host/releases/download/v1.2.3/$n',
            },
        ],
      };

  test('picks the file of the platform', () {
    final r = AppRelease.fromGitHub(release(), '.exe')!;
    expect(r.version, '1.2.3');
    expect(r.fileName, 'BetterCast-Setup-1.2.3.exe');
    expect(r.sha256, 'abc');
    expect(AppRelease.fromGitHub(release(), '.apk')!.fileName, 'BetterCast-1.2.3.apk');
  });

  test('refuses files without checksum or from elsewhere', () {
    expect(AppRelease.fromGitHub(release(digest: null), '.apk'), isNull);
    expect(AppRelease.fromGitHub(release(host: 'https://example.com/x'), '.apk'), isNull);
  });
}
