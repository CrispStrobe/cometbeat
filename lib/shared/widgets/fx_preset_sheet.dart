// WS-W6 — one sheet for saved effect chains, hosted by every rack.
//
// The pattern is `keymap_sheet.dart`'s: ONE shared sheet, several hosts, each
// passing what it has. A panel per surface would drift within a week, and the
// whole point of a preset is that it is not tied to the surface it was made on —
// a chain saved off a tab track should be applicable to a score part.
//
// The host supplies the chain currently in its rack (so "save this" means
// something) and receives the chain the user picked. It does not have to know
// anything about storage, and the sheet does not have to know anything about
// racks.

import 'package:comet_beat/core/audio/fx/fx_chain_codec.dart';
import 'package:comet_beat/core/audio/fx/fx_spec.dart';
import 'package:comet_beat/core/services/fx_preset_store.dart';
import 'package:comet_beat/l10n/app_localizations.dart';
import 'package:comet_beat/shared/widgets/sound_browser_drag.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Show the saved-chain sheet.
///
/// [current] is what the host's rack holds right now; pass an empty list and the
/// save control is simply absent — offering to save nothing is worse than not
/// offering.
///
/// Returns the chain the user chose to apply, or null if they applied nothing
/// (dismissed, or only saved/deleted). The host decides what "apply" means for
/// its own model, which is the only part it can know.
Future<List<FxSpec>?> showFxPresetSheet(
  BuildContext context, {
  List<FxSpec> current = const [],
}) async {
  final prefs = await SharedPreferences.getInstance();
  if (!context.mounted) return null;
  final store = FxPresetStore(prefs);
  return showModalBottomSheet<List<FxSpec>>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => _FxPresetSheet(store: store, current: current),
  );
}

class _FxPresetSheet extends StatefulWidget {
  const _FxPresetSheet({required this.store, required this.current});

  final FxPresetStore store;
  final List<FxSpec> current;

  @override
  State<_FxPresetSheet> createState() => _FxPresetSheetState();
}

class _FxPresetSheetState extends State<_FxPresetSheet> {
  /// ⚠️ Owned by the STATE, not created per dialog.
  ///
  /// The obvious shape — a controller made when the dialog opens and disposed
  /// when it returns — is wrong, and WS-W6 slice 1 hit it: the dialog is still
  /// animating out when the await resumes, and that exit frame rebuilds the
  /// `TextField` against a controller that has just been disposed. It throws
  /// only on that one frame, which is why it survives casual use.
  final _nameController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _saveCurrent() async {
    final l10n = AppLocalizations.of(context)!;
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.fxPresetSaveTitle),
        content: TextField(
          controller: _nameController,
          autofocus: true,
          decoration: InputDecoration(hintText: l10n.fxPresetNameHint),
          onSubmitted: (value) => Navigator.of(ctx).pop(value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(_nameController.text),
            child: Text(l10n.fxPresetSave),
          ),
        ],
      ),
    );
    if (name == null || name.trim().isEmpty || !mounted) return;
    await widget.store.save(name, widget.current);
    if (!mounted) return;
    _nameController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    // ⚠️ A chain string cannot carry per-param automation, so a chain that has
    // any would be saved flattened. Said out loud rather than discovered on the
    // next open.
    final lossy =
        widget.current.isNotEmpty && !fxChainStringIsLossless(widget.current);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.fxPresetsTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(l10n.fxPresetsHint, style: theme.textTheme.bodySmall),
            if (widget.current.isNotEmpty) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  FilledButton.tonalIcon(
                    key: const ValueKey('fx-preset-save'),
                    onPressed: _saveCurrent,
                    icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                    label: Text(l10n.fxPresetSaveCurrent),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      formatFxChain(widget.current),
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
              if (lossy)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    l10n.fxPresetAutomationDropped,
                    key: const ValueKey('fx-preset-lossy'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
            ],
            const SizedBox(height: 8),
            Flexible(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 320),
                child: FxPresetList(
                  onPick: (chain) => Navigator.of(context).pop(chain),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One list for rack pickers, the Home browser and inline drag sources.
class FxPresetList extends StatefulWidget {
  const FxPresetList({this.onPick, this.draggable = false, super.key});

  final ValueChanged<List<FxSpec>>? onPick;
  final bool draggable;

  @override
  State<FxPresetList> createState() => _FxPresetListState();
}

class _FxPresetListState extends State<FxPresetList> {
  late final _store = SharedPreferences.getInstance().then(FxPresetStore.new);

  Future<void> _copy(SavedFxPreset preset) async {
    await Clipboard.setData(ClipboardData(text: preset.chain));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context)!.fxPresetCopied)),
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<FxPresetStore>(
        future: _store,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Text(AppLocalizations.of(context)!.libraryLoadFailed);
          }
          final store = snapshot.data;
          if (store == null) return const LinearProgressIndicator();
          return ListenableBuilder(
            listenable: FxPresetStore.changes,
            builder: (_, __) => _list(store),
          );
        },
      );

  Widget _list(FxPresetStore store) {
    final l10n = AppLocalizations.of(context)!;
    final presets = store.list();
    if (presets.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Text(l10n.fxPresetsEmpty),
      );
    }
    return ListView.builder(
      shrinkWrap: widget.onPick != null,
      itemCount: presets.length,
      itemBuilder: (context, index) {
        final preset = presets[index];
        final key = ValueKey('fx-preset-${preset.name}');
        final valid = preset.specs.isNotEmpty;
        final pick = widget.onPick;
        final tile = ListTile(
          key: widget.draggable && valid ? null : key,
          dense: true,
          title: Text(preset.name),
          subtitle: Text(
            valid ? preset.chain : l10n.fxPresetInvalid,
            maxLines: widget.draggable ? 2 : null,
            overflow: widget.draggable ? TextOverflow.ellipsis : null,
          ),
          onTap: pick == null || !valid ? null : () => pick(preset.specs),
          trailing: pick != null
              ? IconButton(
                  icon: const Icon(Icons.delete_outline, size: 18),
                  tooltip:
                      MaterialLocalizations.of(context).deleteButtonTooltip,
                  onPressed: () => store.remove(preset.name),
                )
              : widget.draggable
                  ? Icon(valid ? Icons.drag_indicator : Icons.warning_amber)
                  : IconButton(
                      tooltip: l10n.dawCopyChain,
                      icon: const Icon(Icons.copy),
                      onPressed: () => _copy(preset),
                    ),
        );
        if (!widget.draggable || !valid) return tile;
        return SoundBrowserDrag<SavedFxPreset>(
          key: key,
          data: preset,
          label: preset.name,
          child: tile,
        );
      },
    );
  }
}
