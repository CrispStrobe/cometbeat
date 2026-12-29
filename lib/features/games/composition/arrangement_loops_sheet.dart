part of 'loop_mixer_screen.dart';

/// Audition the latest source of any groove clip. Only an explicit replace
/// changes the timeline, so trying a variation never overwrites a recording.
class _ArrangementLoopsSheet extends StatelessWidget {
  const _ArrangementLoopsSheet({required this.daw, required this.current});

  final DawService daw;
  final GrooveSource? Function() current;

  String _position(DawGroovePass pass) {
    final ms = pass.clip.startMs.round();
    final seconds = (ms ~/ 1000 % 60).toString().padLeft(2, '0');
    final fraction = (ms % 1000).toString().padLeft(3, '0');
    return '${pass.lane} · ${ms ~/ 60000}:$seconds.$fraction';
  }

  Future<void> _replace(BuildContext context, DawGroovePass pass) async {
    final source = current();
    if (source == null) return;
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(_position(pass)),
        content: Text(l10n.loopArrangementConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
          ),
          FilledButton(
            key: const Key('loop-confirm-replace'),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.loopArrangementReplace),
          ),
        ],
      ),
    );
    if (!context.mounted || confirmed != true) return;
    if (!daw.replaceGroovePass(
      pass,
      source.spec,
      masterFxChain: source.masterFxChain,
    )) {
      // A snackbar from the underlying editor would sit behind this sheet.
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          content: Text(l10n.loopArrangementChanged),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(MaterialLocalizations.of(ctx).okButtonLabel),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SafeArea(
      top: false,
      child: FractionallySizedBox(
        heightFactor: 0.8,
        child: ListenableBuilder(
          listenable: Listenable.merge([daw, daw.history]),
          builder: (_, __) {
            final passes = daw.groovePasses;
            final canReplace = current() != null;
            return ListView.builder(
              itemCount: passes.length + 1,
              itemBuilder: (_, i) {
                if (i == 0) {
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 12, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                l10n.loopArrangementLoops,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                            ),
                            IconButton(
                              tooltip: l10n.loopArrangementUndo,
                              icon: const Icon(Icons.undo),
                              onPressed: daw.canUndo ? daw.undo : null,
                            ),
                            IconButton(
                              tooltip: l10n.loopArrangementRedo,
                              icon: const Icon(Icons.redo),
                              onPressed: daw.canRedo ? daw.redo : null,
                            ),
                          ],
                        ),
                        Text(
                          passes.isEmpty
                              ? l10n.loopArrangementEmpty
                              : l10n.loopArrangementHint,
                        ),
                      ],
                    ),
                  );
                }
                final pass = passes[i - 1];
                final id = '${pass.track}-${pass.index}';
                final bpm = l10n.loopStyleBpm(pass.spec.tempoBpm.toString());
                return ListTile(
                  key: ValueKey('loop-launch-$id'),
                  leading: const Icon(Icons.play_circle_outline),
                  title: Text(_position(pass)),
                  subtitle: Text('$bpm · ${pass.spec.meter.signature}'),
                  onTap: () => Navigator.pop(context, pass),
                  trailing: IconButton(
                    key: ValueKey('loop-replace-$id'),
                    tooltip: l10n.loopArrangementReplace,
                    icon: const Icon(Icons.swap_horiz),
                    onPressed:
                        canReplace ? () => _replace(context, pass) : null,
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
