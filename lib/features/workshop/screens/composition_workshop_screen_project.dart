part of 'composition_workshop_screen.dart';

enum _ProjectAction { update, add, open }

extension _WorkshopProjectMenu on _CompositionWorkshopScreenState {
  Future<void> _showProjectTracks() async {
    final service = _projects;
    if (service == null) return;
    final l = AppLocalizations.of(context)!;
    final link = _projectLink;
    final linked = _linkedScoreTrack;
    final tracks = service.tracksOf(AppMode.score).where(
          (track) => track.isReadable && track.document is MultiPartScore,
        );
    final action = await showDialog<({_ProjectAction kind, String? id})>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(l.workshopProjectTracks),
        children: [
          if (linked != null)
            ListTile(
              leading: const Icon(Icons.save_outlined),
              title: Text(l.workshopProjectUpdate(linked.name)),
              enabled: _hasPlayableContent,
              onTap: () => Navigator.pop(
                ctx,
                (kind: _ProjectAction.update, id: linked.id),
              ),
            ),
          ListTile(
            leading: const Icon(Icons.add),
            title: Text(l.projectAddTrack),
            enabled: _hasPlayableContent,
            onTap: () =>
                Navigator.pop(ctx, (kind: _ProjectAction.add, id: null)),
          ),
          for (final track in tracks)
            ListTile(
              leading: const Icon(Icons.music_note),
              title: Text(track.name),
              subtitle: Text(l.projectOpen),
              onTap: () =>
                  Navigator.pop(ctx, (kind: _ProjectAction.open, id: track.id)),
            ),
        ],
      ),
    );
    if (action == null || !mounted || service != _projects) return;
    final messenger = ScaffoldMessenger.of(context);
    void notify(String message) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }

    switch (action.kind) {
      case _ProjectAction.update:
        final saved = identical(link, _projectLink) && writeBackToProject();
        notify(saved ? l.workshopProjectUpdated : l.workshopProjectBlocked);
      case _ProjectAction.add:
        final title = _scoreTitle.trim();
        final added =
            addToProject(name: title.isEmpty ? l.workshopTitle : title);
        if (added != null) notify(l.projectAdded);
      case _ProjectAction.open:
        final track = tracks.firstWhere((t) => t.id == action.id);
        if (_hasPlayableContent || _mpd.canUndo || _mpd.canRedo) {
          final replace = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              content: Text(l.projectOpenConfirm(track.name)),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text(l.projectOpen),
                ),
              ],
            ),
          );
          if (!mounted || replace != true || service != _projects) return;
        }
        if (!identical(service.track(track.id)?.document, track.document) ||
            !openProjectTrack(track.id)) {
          notify(l.projectOpenFailed(track.name));
        }
    }
  }
}
