import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../player/player_providers.dart';
import 'providers.dart';

const _repo = 'polo5922/BetterCast';

/// A published version, with the file made for this platform.
class AppRelease {
  const AppRelease({
    required this.version,
    required this.notes,
    required this.fileName,
    required this.url,
    required this.size,
    required this.sha256,
  });

  final String version;
  final String notes;
  final String fileName;
  final String url;
  final int size;
  final String sha256;

  /// Reads GitHub's "latest release" answer. Null when it has no usable file
  /// for a platform whose installer ends with [extension].
  static AppRelease? fromGitHub(Map<String, dynamic> json, String extension) {
    final version = (json['tag_name'] as String? ?? '').replaceFirst('v', '');
    for (final a in (json['assets'] as List? ?? const []).cast<Map<dynamic, dynamic>>()) {
      final name = a['name'] as String? ?? '';
      final url = a['browser_download_url'] as String? ?? '';
      final digest = a['digest'] as String? ?? '';
      // Nothing gets installed without a checksum, or from another repository.
      if (!name.endsWith(extension) ||
          !RegExp(r'^[\w.\-]+$').hasMatch(name) ||
          !url.startsWith('https://github.com/$_repo/releases/download/') ||
          !digest.startsWith('sha256:')) {
        continue;
      }
      return AppRelease(
        version: version,
        notes: (json['body'] as String? ?? '').trim(),
        fileName: name,
        url: url,
        size: a['size'] as int? ?? 0,
        sha256: digest.substring('sha256:'.length),
      );
    }
    return null;
  }
}

/// True when [candidate] ("1.10.0") is a later version than [current].
bool isNewerVersion(String candidate, String current) {
  List<int> parts(String v) =>
      [for (final x in v.split(RegExp(r'[+\-]')).first.split('.')) int.tryParse(x) ?? 0];
  final a = parts(candidate), b = parts(current);
  for (var i = 0; i < 3; i++) {
    final x = i < a.length ? a[i] : 0, y = i < b.length ? b[i] : 0;
    if (x != y) return x > y;
  }
  return false;
}

class UpdateState {
  const UpdateState({
    this.current = '',
    this.release,
    this.dismissed = false,
    this.checking = false,
    this.progress,
    this.error,
  });

  /// Installed version.
  final String current;

  /// The newer version, if there is one.
  final AppRelease? release;

  /// The user closed the banner for this version.
  final bool dismissed;
  final bool checking;

  /// 0..1 while downloading, null otherwise.
  final double? progress;
  final String? error;

  UpdateState copyWith({
    String? current,
    AppRelease? release,
    bool? dismissed,
    bool? checking,
    double? Function()? progress,
    String? Function()? error,
  }) =>
      UpdateState(
        current: current ?? this.current,
        release: release ?? this.release,
        dismissed: dismissed ?? this.dismissed,
        checking: checking ?? this.checking,
        progress: progress == null ? this.progress : progress(),
        error: error == null ? this.error : error(),
      );
}

/// Looks for new versions on the project's GitHub releases, downloads and
/// installs them.
class Updates extends Notifier<UpdateState> {
  static const _channel = MethodChannel('bettercast/updates');
  static const _dismissedKey = 'update_dismissed';
  static const _interval = Duration(hours: 6);

  final _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 30),
  ));
  DateTime? _lastCheck;
  CancelToken? _download;

  static bool get supported => Platform.isAndroid || Platform.isWindows;

  @override
  UpdateState build() {
    ref.onDispose(() => _dio.close(force: true));
    return const UpdateState();
  }

  /// Silent check, at most every few hours.
  Future<void> checkIfDue() async {
    final last = _lastCheck;
    if (last != null && DateTime.now().difference(last) < _interval) return;
    try {
      await check();
    } catch (e) {
      debugPrint('update check: $e'); // offline: the next check will tell
    }
  }

  /// Returns true when a newer version exists. Throws when GitHub can't be
  /// reached.
  Future<bool> check() async {
    if (!supported || state.checking || state.progress != null) return state.release != null;
    state = state.copyWith(checking: true);
    try {
      final info = await PackageInfo.fromPlatform();
      state = state.copyWith(current: info.version);
      // The demo build is another app: it can't be updated with the real one.
      if (info.packageName.endsWith('.demo')) return false;
      final res = await _dio.get<Map<String, dynamic>>(
        'https://api.github.com/repos/$_repo/releases/latest',
        options: Options(headers: {'Accept': 'application/vnd.github+json'}),
      );
      _lastCheck = DateTime.now();
      final release = AppRelease.fromGitHub(res.data!, Platform.isAndroid ? '.apk' : '.exe');
      if (release == null || !isNewerVersion(release.version, info.version)) return false;
      state = state.copyWith(
        release: release,
        dismissed: ref.read(localDbProvider).getKv(_dismissedKey) == release.version,
      );
      return true;
    } finally {
      state = state.copyWith(checking: false);
    }
  }

  /// Hides the banner until the version after this one.
  void dismiss() {
    ref.read(localDbProvider).setKv(_dismissedKey, state.release?.version);
    state = state.copyWith(dismissed: true);
  }

  void cancel() => _download?.cancel();

  /// Downloads the new version (once), checks it and opens the installer.
  Future<void> install() async {
    final release = state.release;
    if (release == null || state.progress != null) return;
    state = state.copyWith(progress: () => 0, error: () => null);
    final token = _download = CancelToken();
    try {
      final dir = Directory(p.join((await getTemporaryDirectory()).path, 'bettercast_updates'));
      final file = File(p.join(dir.path, release.fileName));
      // Kept from an earlier try (e.g. Android asked for a permission first)?
      if (!await _isIntact(file, release)) {
        if (await dir.exists()) await dir.delete(recursive: true);
        await dir.create(recursive: true);
        final part = File('${file.path}.part');
        var shown = 0.0;
        await _dio.download(
          release.url,
          part.path,
          cancelToken: token,
          onReceiveProgress: (done, total) {
            final size = total > 0 ? total : release.size;
            if (size <= 0) return;
            final v = (done / size).clamp(0.0, 1.0);
            if (v - shown < 0.01 && v < 1) return;
            shown = v;
            state = state.copyWith(progress: () => v);
          },
        );
        if (!await _isIntact(part, release)) {
          await part.delete();
          throw const _UpdateError('Le fichier téléchargé est incomplet ou abîmé. Réessaie.');
        }
        await part.rename(file.path);
      }
      await _open(file);
    } on DioException catch (e) {
      if (!CancelToken.isCancel(e)) {
        state = state.copyWith(
            error: () => 'Téléchargement impossible. Vérifie ta connexion et réessaie.');
      }
    } catch (e) {
      debugPrint('update: $e');
      state = state.copyWith(
          error: () => e is _UpdateError ? e.message : "L'installation n'a pas pu démarrer.");
    } finally {
      _download = null;
      state = state.copyWith(progress: () => null);
    }
  }

  Future<bool> _isIntact(File file, AppRelease release) async {
    if (!await file.exists()) return false;
    return (await sha256.bind(file.openRead()).first).toString() == release.sha256;
  }

  Future<void> _open(File file) async {
    // Also saves the position: installing closes the app.
    await ref.read(playerProvider).pause();
    if (Platform.isAndroid) {
      await _channel.invokeMethod<void>('install', file.path);
      return;
    }
    // The installer replaces the app's files, then starts it again.
    await Process.start(
      file.path,
      const ['/SILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/FORCECLOSEAPPLICATIONS', '/RELAUNCH'],
      mode: ProcessStartMode.detached,
    );
    exit(0);
  }
}

class _UpdateError implements Exception {
  const _UpdateError(this.message);
  final String message;
}

final updatesProvider = NotifierProvider<Updates, UpdateState>(Updates.new);
