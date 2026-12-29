import 'package:comet_beat/core/audio/fx/fx_spec.dart';
import 'package:comet_beat/core/services/fx_preset_store.dart';
import 'package:comet_beat/features/sound_lab/instrument_library_store.dart';
import 'package:comet_beat/features/sound_lab/my_instruments_sheet.dart';
import 'package:comet_beat/l10n/app_localizations.dart';
import 'package:comet_beat/shared/widgets/fx_preset_sheet.dart';
import 'package:flutter/material.dart';

/// Inline so the browser and the editor remain in the same gesture area.
class SoundBrowserDock extends StatelessWidget {
  const SoundBrowserDock({
    required this.open,
    required this.onClose,
    required this.showVoices,
    required this.child,
    super.key,
  });

  final bool open;
  final VoidCallback onClose;
  final bool showVoices;
  final Widget child;

  static bool fits(double width) => width >= 1100;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (_, bounds) {
          final visible = open && fits(bounds.maxWidth);
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Keep the editor mounted while toggling or resizing the dock.
              SizedBox(
                width: visible ? 300 : 0,
                child: visible
                    ? _Browser(showVoices: showVoices, onClose: onClose)
                    : null,
              ),
              Expanded(child: child),
            ],
          );
        },
      );
}

class _Browser extends StatelessWidget {
  const _Browser({required this.showVoices, required this.onClose});

  final bool showVoices;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    showVoices ? l10n.soundLibraryTitle : l10n.dawSavedChains,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                CloseButton(onPressed: onClose),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              showVoices ? l10n.browserChannelHint : l10n.browserLaneHint,
              style: theme.textTheme.bodySmall,
            ),
          ),
          Expanded(
            child: showVoices
                ? DefaultTabController(
                    length: 2,
                    child: Column(
                      children: [
                        TabBar(
                          isScrollable: true,
                          tabAlignment: TabAlignment.start,
                          tabs: [
                            Tab(
                              key: const Key('browser-tab-instruments'),
                              text: l10n.soundLibraryCatInstruments,
                            ),
                            Tab(
                              key: const Key('browser-tab-presets'),
                              text: l10n.dawSavedChains,
                            ),
                          ],
                        ),
                        Expanded(
                          child: TabBarView(
                            // Horizontal motion belongs to the drag sources.
                            physics: const NeverScrollableScrollPhysics(),
                            children: [
                              MyInstrumentsSheet(
                                store: InstrumentLibraryStore(),
                                pickable: false,
                                includeBuiltIns: true,
                                draggable: true,
                              ),
                              const FxPresetList(draggable: true),
                            ],
                          ),
                        ),
                      ],
                    ),
                  )
                : const FxPresetList(draggable: true),
          ),
        ],
      ),
    );
  }
}

/// Presets replace a rack. Only tracker headers also accept voices.
/// Keep these types separate from the clipboard's music documents.
class SoundDropTarget extends StatelessWidget {
  const SoundDropTarget({
    required this.onPreset,
    required this.child,
    this.onVoice,
    super.key,
  });

  final ValueChanged<List<FxSpec>> onPreset;
  final ValueChanged<SavedInstrument>? onVoice;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final voice = onVoice;
    final rack = DragTarget<SavedFxPreset>(
      onWillAcceptWithDetails: (details) => details.data.specs.isNotEmpty,
      onAcceptWithDetails: (details) {
        final chain = details.data.specs;
        if (chain.isNotEmpty) onPreset(chain);
      },
      builder: (_, candidates, __) =>
          _highlight(context, candidates.isNotEmpty, child),
    );
    if (voice == null) return rack;
    return DragTarget<SavedInstrument>(
      onAcceptWithDetails: (details) => voice(details.data),
      builder: (_, candidates, __) =>
          _highlight(context, candidates.isNotEmpty, rack),
    );
  }

  Widget _highlight(BuildContext context, bool active, Widget content) =>
      DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: active
              ? Border.all(
                  color: Theme.of(context).colorScheme.primary,
                  width: 3,
                )
              : null,
        ),
        child: content,
      );
}
