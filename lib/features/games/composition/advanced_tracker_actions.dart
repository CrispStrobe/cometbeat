part of 'advanced_tracker_screen.dart';

class _TrackerAction {
  const _TrackerAction(this.icon, this.label, this.run, {this.selected});

  final IconData icon;
  final String label;
  final VoidCallback? run;
  final bool? selected;
}

class _TrackerGroup {
  const _TrackerGroup(this.icon, this.label, this.actions);

  final IconData icon;
  final String label;
  final List<_TrackerAction> actions;
}

extension _AdvancedTrackerActions on _AdvancedTrackerScreenState {
  void _showShortcuts() => showKeymapSheet(
        context,
        keymap: _keymap,
        supported: _AdvancedTrackerScreenState.kTrackerIntents,
        service: _keymapService,
      );

  /// On phones put the menu first so it never starts off-screen. Show the
  /// direct shortcuts when the title and all actions fit side by side.
  List<Widget> _toolbarActions(
    AppLocalizations l10n, {
    required bool compact,
    required bool canDock,
  }) {
    return [
      if (compact)
        IconButton(
          key: const ValueKey('tracker-actions'),
          tooltip: l10n.dawMoreActions,
          icon: const Icon(Icons.more_vert),
          onPressed: () => _showActions(l10n),
        ),
      if (canDock)
        IconButton(
          key: const ValueKey('tracker-browser-toggle'),
          tooltip: l10n.soundLibraryTitle,
          isSelected: _browserOpen,
          icon: const Icon(Icons.library_music_outlined),
          selectedIcon: const Icon(Icons.library_music),
          onPressed: () => _rebuild(() => _browserOpen = !_browserOpen),
        ),
      if (!compact) ...[
        IconButton(
          icon: const Icon(Icons.undo),
          tooltip: l10n.myMelodyUndo,
          onPressed: _canUndo ? _undo : null,
        ),
        IconButton(
          icon: const Icon(Icons.redo),
          tooltip: l10n.workshopRedo,
          onPressed: _canRedo ? _redo : null,
        ),
        IconButton(
          key: const ValueKey('tracker-tray-put'),
          icon: const Icon(Icons.content_paste_go),
          tooltip: l10n.trayPutSong,
          onPressed: putOnTray,
        ),
        IconButton(
          key: const ValueKey('tracker-tray-toggle'),
          icon: Icon(_trayOpen ? Icons.inbox : Icons.inbox_outlined),
          tooltip: l10n.trayTitle,
          onPressed: () => _rebuild(() => _trayOpen = !_trayOpen),
        ),
        IconButton(
          icon: const Icon(Icons.keyboard),
          tooltip: l10n.trackerKeyHelp,
          onPressed: _showShortcuts,
        ),
        // WS-T1 — following was hardcoded ON with no way to turn it off.
        // That mattered less when the view moved once per row; now that it
        // glides continuously, anyone editing while the song plays needs
        // the switch.
        IconButton(
          icon: Icon(
            _followPlay ? Icons.center_focus_strong : Icons.center_focus_weak,
          ),
          isSelected: _followPlay,
          tooltip: l10n.trackerFollow,
          onPressed: () => setFollowPlay(!_followPlay),
        ),
        IconButton(
          icon: Icon(_inspect ? Icons.search_off : Icons.search),
          isSelected: _inspect,
          tooltip: l10n.inspectMode,
          onPressed: () => _rebuild(() => _inspect = !_inspect),
        ),
        IconButton(
          icon: const Icon(Icons.child_care),
          tooltip: l10n.trackerModeToBeginner,
          onPressed: _toBeginner,
        ),
        // (Play song lives in the transport row next to Play/Stop.)
        IconButton(
          icon: const Icon(Icons.tune),
          tooltip: l10n.trackerMixer,
          onPressed: () => _showMixer(l10n),
        ),
        IconButton(
          icon: Badge(
            isLabelVisible: _activeInstrument > 0,
            label: Text('$_activeInstrument'),
            child: const Icon(Icons.queue_music),
          ),
          tooltip: l10n.trackerInstruments,
          onPressed: _showInstrumentPanel,
        ),
      ],
      _blockMenu(l10n),
      if (!compact)
        IconButton(
          icon: const Icon(Icons.delete_sweep_outlined),
          tooltip: l10n.trackerClear,
          onPressed: _confirmClearAll,
        ),
      // E4 — the shared "Open in…" action. Restricted to what this screen
      // can actually PUSH: offering a destination it has no route to
      // would convert the user's song and then drop it.
      OpenInMenu(
        from: AppMode.tracker,
        // WS-X1 — when this screen is editing a project track, say so:
        // a tracker target is LIVE (edits travel back), everything else
        // is a copy. Null when there is no project link, which keeps the
        // pre-project wording exactly as it was.
        liveKind: hasLiveProjectLink ? AppMode.tracker : null,
        targets: const [AppMode.tab, AppMode.score],
        documentBuilder: () => _song,
        onConverted: _openConvertedElsewhere,
      ),

      if (!compact)
        PopupMenuButton<VoidCallback>(
          icon: const Icon(Icons.more_vert),
          tooltip: l10n.dawMoreActions,
          onSelected: (run) => run(),
          itemBuilder: (ctx) => [
            for (final group in _actionGroups(l10n, compact: false)) ...[
              PopupMenuItem<VoidCallback>(
                enabled: false,
                child: Text(
                  group.label,
                  style: Theme.of(ctx).textTheme.labelMedium,
                ),
              ),
              for (final action in group.actions)
                PopupMenuItem<VoidCallback>(
                  value: action.run,
                  enabled: action.run != null,
                  child: Row(
                    children: [
                      Icon(action.icon, size: 20),
                      const SizedBox(width: 12),
                      Expanded(child: Text(action.label)),
                    ],
                  ),
                ),
            ],
          ],
        ),
    ];
  }

  /// The sheet returns the selected command. Run it on the editor after the
  /// sheet pops, so a new picker or dialog uses the editor's navigator.
  Future<void> _showActions(AppLocalizations l10n) async {
    final groups = _actionGroups(l10n, compact: true);
    final run = await showModalBottomSheet<VoidCallback>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        top: false,
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final group in groups)
              ExpansionTile(
                key: PageStorageKey(group.label),
                leading: Icon(group.icon),
                title: Text(group.label),
                children: [
                  for (final action in group.actions)
                    ListTile(
                      contentPadding:
                          const EdgeInsetsDirectional.only(start: 32, end: 16),
                      leading: Icon(action.icon),
                      title: Text(action.label),
                      enabled: action.run != null,
                      selected: action.selected ?? false,
                      trailing: action.selected == true
                          ? const Icon(Icons.check)
                          : null,
                      onTap: action.run == null
                          ? null
                          : () => Navigator.pop(ctx, action.run),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
    if (mounted) run?.call();
  }

  List<_TrackerGroup> _actionGroups(
    AppLocalizations l, {
    required bool compact,
  }) =>
      [
        _TrackerGroup(Icons.folder_open, l.trackerMenuOpenLibrary, [
          _TrackerAction(
            Icons.library_music_outlined,
            l.musicPickerTitle,
            _addMusic,
          ),
          _TrackerAction(
            Icons.library_music,
            l.trackerSoundLibrary,
            _showSoundLibrary,
          ),
          _TrackerAction(
            Icons.file_open_outlined,
            l.trackerImportScore,
            _importScore,
          ),
          _TrackerAction(
            Icons.library_music,
            l.trackerImportMod,
            _importModule,
          ),
          _TrackerAction(Icons.download_outlined, l.trackerLoadSong, _loadSong),
          _TrackerAction(Icons.auto_awesome, l.trackerLoadDemo, _loadDemo),
          _TrackerAction(
            Icons.auto_fix_high,
            l.trackerStarterBeat,
            _applyStarterBeat,
          ),
        ]),
        if (compact) ...[
          _TrackerGroup(Icons.edit_outlined, l.trackerMenuEdit, [
            _TrackerAction(Icons.undo, l.myMelodyUndo, _canUndo ? _undo : null),
            _TrackerAction(Icons.redo, l.workshopRedo, _canRedo ? _redo : null),
            _TrackerAction(Icons.add, l.trackerAddTrack, addTrack),
            _TrackerAction(
              Icons.queue_music,
              l.trackerInstruments,
              _showInstrumentPanel,
            ),
            _TrackerAction(Icons.piano, l.trackerChord, _showChordSheet),
            _TrackerAction(Icons.content_paste_go, l.trayPutSong, putOnTray),
            _TrackerAction(
              Icons.delete_sweep_outlined,
              l.trackerClear,
              _confirmClearAll,
            ),
          ]),
          _TrackerGroup(Icons.play_circle_outline, l.trackerMenuPlayback, [
            _TrackerAction(Icons.playlist_play, l.trackerPlaySong, _playSong),
            _TrackerAction(
              Icons.repeat,
              l.trackerLoop,
              () => _rebuild(() => _loopOn = !_loopOn),
              selected: _loopOn,
            ),
            _TrackerAction(
              Icons.av_timer,
              l.trackerMetronome,
              () => _rebuild(() => _metronome = !_metronome),
              selected: _metronome,
            ),
            _TrackerAction(Icons.tune, l.trackerMixer, () => _showMixer(l)),
            _TrackerAction(
              Icons.view_agenda_outlined,
              l.trackerPattern,
              () => _showArrangementSheet(l),
            ),
            _TrackerAction(
              Icons.settings_outlined,
              l.settingsTitle,
              () => _showTrackerSettingsSheet(l),
            ),
          ]),
          _TrackerGroup(Icons.visibility_outlined, l.trackerMenuView, [
            _TrackerAction(Icons.piano, l.trackerPianoRoll, _showPianoRoll),
            _TrackerAction(
              Icons.grid_view,
              l.trackerSongOverview,
              _showOrderOverview,
            ),
            _TrackerAction(
              Icons.timeline,
              l.trackerFlowTimeline,
              _showFlowTimeline,
            ),
            _TrackerAction(Icons.straighten, l.trackerBeatsAndBars, _pickMeter),
            _TrackerAction(
              Icons.center_focus_strong,
              l.trackerFollow,
              () => setFollowPlay(!_followPlay),
              selected: _followPlay,
            ),
            _TrackerAction(
              Icons.search,
              l.inspectMode,
              () => _rebuild(() => _inspect = !_inspect),
              selected: _inspect,
            ),
            _TrackerAction(
              Icons.inbox_outlined,
              l.trayTitle,
              () => _rebuild(() => _trayOpen = !_trayOpen),
              selected: _trayOpen,
            ),
            _TrackerAction(Icons.keyboard, l.trackerKeyHelp, _showShortcuts),
            _TrackerAction(
              Icons.child_care,
              l.trackerModeToBeginner,
              _toBeginner,
            ),
          ]),
        ],
        _TrackerGroup(Icons.save_outlined, l.trackerMenuSaveExport, [
          _TrackerAction(
            Icons.bookmark_add_outlined,
            l.trackerSaveSong,
            _saveToSongBook,
          ),
          _TrackerAction(
            Icons.playlist_add,
            l.projectAddTrack,
            _addToProjectFromMenu,
          ),
          _TrackerAction(Icons.download, l.audioExportTitle, _exportDoor),
          _TrackerAction(Icons.library_add, l.dawSend, sendToDaw),
        ]),
        _TrackerGroup(Icons.ios_share, l.trackerMenuShareSend, [
          _TrackerAction(Icons.ios_share, l.trackerShareSong, _shareSong),
          _TrackerAction(Icons.upload, l.beatShare, shareBeat),
          _TrackerAction(
            Icons.download,
            l.beatLoadShared,
            canLoadSharedBeat ? loadSharedBeat : null,
          ),
          _TrackerAction(
            Icons.upload,
            l.tuneShare,
            _melodicIndex() >= 0 ? shareMelody : null,
          ),
          _TrackerAction(
            Icons.download,
            l.tuneLoadShared,
            canLoadSharedMelody ? loadSharedMelody : null,
          ),
          if (!compact)
            _TrackerAction(
              Icons.timeline,
              l.trackerFlowTimeline,
              _showFlowTimeline,
            ),
          _TrackerAction(
            Icons.edit_note,
            l.trackerOpenWorkshop,
            _openInWorkshop,
          ),
        ]),
      ];
}
