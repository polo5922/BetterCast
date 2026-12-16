import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/updates.dart';

/// Thin strip shown when a new version can be installed.
class UpdateBanner extends ConsumerWidget {
  const UpdateBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final u = ref.watch(updatesProvider);
    final release = u.release;
    final s = Theme.of(context).colorScheme;
    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      child: release == null || (u.dismissed && u.progress == null)
          ? const SizedBox(width: double.infinity)
          : Material(
              color: s.primaryContainer,
              child: InkWell(
                onTap: () => showUpdateDialog(context),
                child: Padding(
                  padding: const EdgeInsets.only(left: 16, right: 4),
                  child: Row(children: [
                    Icon(Icons.system_update_alt_rounded, size: 18, color: s.onPrimaryContainer),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        u.progress == null
                            ? 'Version ${release.version} disponible'
                            : 'Téléchargement… ${(u.progress! * 100).round()} %',
                        style: Theme.of(context)
                            .textTheme
                            .labelLarge
                            ?.copyWith(color: s.onPrimaryContainer),
                      ),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(foregroundColor: s.onPrimaryContainer),
                      onPressed: () => showUpdateDialog(context),
                      child: Text(u.progress == null ? 'Mettre à jour' : 'Voir'),
                    ),
                    if (u.progress == null)
                      IconButton(
                        tooltip: 'Plus tard',
                        icon: Icon(Icons.close_rounded, size: 18, color: s.onPrimaryContainer),
                        onPressed: () => ref.read(updatesProvider.notifier).dismiss(),
                      ),
                  ]),
                ),
              ),
            ),
    );
  }
}

/// What's new, then download and install.
Future<void> showUpdateDialog(BuildContext context) => showDialog<void>(
      context: context,
      useRootNavigator: true,
      builder: (_) => const _UpdateDialog(),
    );

class _UpdateDialog extends ConsumerWidget {
  const _UpdateDialog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final u = ref.watch(updatesProvider);
    final updates = ref.read(updatesProvider.notifier);
    final release = u.release;
    if (release == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final busy = u.progress != null;
    final megabytes = (release.size / 1000000).round();
    return AlertDialog(
      title: Text('BetterCast ${release.version}'),
      content: SizedBox(
        width: 420,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Version installée : ${u.current} · $megabytes Mo à télécharger',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          if (release.notes.isNotEmpty) ...[
            const SizedBox(height: 12),
            Flexible(child: SingleChildScrollView(child: Text(_plainNotes(release.notes)))),
          ],
          if (busy) ...[
            const SizedBox(height: 20),
            LinearProgressIndicator(value: u.progress! >= 1 ? null : u.progress),
            const SizedBox(height: 6),
            Text(
              u.progress! >= 1 ? 'Vérification…' : 'Téléchargement… ${(u.progress! * 100).round()} %',
              style: theme.textTheme.bodySmall,
            ),
          ],
          if (u.error != null) ...[
            const SizedBox(height: 12),
            Text(u.error!, style: TextStyle(color: theme.colorScheme.error)),
          ],
        ]),
      ),
      actions: [
        TextButton(
          onPressed: () {
            if (busy) {
              updates.cancel();
            } else {
              Navigator.pop(context);
            }
          },
          child: Text(busy ? 'Annuler' : 'Plus tard'),
        ),
        FilledButton(
          onPressed: busy ? null : updates.install,
          child: const Text('Installer'),
        ),
      ],
    );
  }
}

/// Release notes are light Markdown: show them as plain text.
String _plainNotes(String md) => md
    .replaceAll('\r\n', '\n')
    .replaceAll(RegExp(r'^#+\s*', multiLine: true), '')
    .replaceAll(RegExp(r'^[-*]\s+', multiLine: true), '• ')
    .replaceAll(RegExp(r'\*\*|`'), '');
