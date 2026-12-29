// The home browser shares the Sound Library's store and catalog. Only a
// project or template can replace the active project and close with a name.

import 'package:comet_beat/core/project/project_templates.dart';
import 'package:comet_beat/core/services/project_service.dart';
import 'package:comet_beat/core/services/project_store.dart';
import 'package:comet_beat/features/library/content_source.dart';
import 'package:comet_beat/features/library/source_registry.dart'
    show defaultHttpGet;
import 'package:comet_beat/features/library/sources/cometbeat_catalog_source.dart';
import 'package:comet_beat/features/sound_lab/catalog_browse_sheet.dart';
import 'package:comet_beat/features/sound_lab/instrument_library_store.dart';
import 'package:comet_beat/features/sound_lab/my_instruments_sheet.dart';
import 'package:comet_beat/l10n/app_localizations.dart';
import 'package:comet_beat/shared/widgets/fx_preset_sheet.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Shows the projects browser. Returns the name that was opened, or null.
Future<String?> showProjectBrowserSheet(
  BuildContext context, {
  required ProjectService service,
  ProjectStore? store,
  ContentSource? catalogSource,
}) async {
  final ProjectStore resolved;
  final List<SavedProject> saved;
  try {
    resolved = store ?? ProjectStore(await SharedPreferences.getInstance());
    saved = await resolved.list();
  } catch (error) {
    debugPrint('[Projects] $error');
    if (context.mounted) {
      final message = AppLocalizations.of(context)!.dawProjectOpenFailed;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
    return null;
  }
  if (!context.mounted) return null;
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheet) => _ProjectBrowser(
      service: service,
      store: resolved,
      saved: saved,
      catalogSource: catalogSource,
    ),
  );
}

class _ProjectBrowser extends StatefulWidget {
  const _ProjectBrowser({
    required this.service,
    required this.store,
    required this.saved,
    this.catalogSource,
  });

  final List<SavedProject> saved;
  final ContentSource? catalogSource;
  final ProjectService service;
  final ProjectStore store;

  @override
  State<_ProjectBrowser> createState() => _ProjectBrowserState();
}

class _ProjectBrowserState extends State<_ProjectBrowser> {
  late List<SavedProject> _saved = widget.saved;

  final _sounds = InstrumentLibraryStore();
  late final _catalog =
      widget.catalogSource ?? CometbeatCatalogSource.sounds(defaultHttpGet);

  /// One controller for the whole sheet, disposed with it.
  ///
  /// NOT created per dialog and disposed when the dialog returns, which is the
  /// obvious shape and is wrong: the dialog is still animating out when the
  /// await resumes, and the frame it paints on the way rebuilds the `TextField`
  /// against a controller that has just been disposed. It throws, and it throws
  /// only in the exit frame, which is why the pattern survives casual testing.
  final TextEditingController _nameField = TextEditingController();

  @override
  void dispose() {
    _nameField.dispose();
    super.dispose();
  }

  Future<void> _run(
    Future<void> Function() action, {
    bool opening = false,
  }) async {
    try {
      await action();
    } catch (error) {
      debugPrint('[Projects] $error');
      if (!mounted) return;
      final strings = AppLocalizations.of(context)!;
      final message =
          opening ? strings.dawProjectOpenFailed : strings.dawProjectSaveFailed;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    final entries = await widget.store.list();
    if (mounted) setState(() => _saved = entries);
  }

  Future<void> _saveCurrent() async {
    final l10n = AppLocalizations.of(context)!;
    final name = await _askForName(
      title: l10n.projectSave,
      initial: widget.service.name,
    );
    if (name == null || name.trim().isEmpty) return;
    if (!mounted) return;
    final snapshot = widget.service.project;
    await widget.store.save(name, snapshot.copyWith(name: name.trim()));
    if (!mounted) return;
    // The saved name becomes the project's name, so the next save offers it
    // rather than "Untitled" — the browser and the project agree on what this
    // thing is called.
    if (identical(widget.service.project, snapshot)) {
      widget.service.rename(name.trim());
    }
    await _refresh();
  }

  Future<void> _open(SavedProject saved) async {
    final l10n = AppLocalizations.of(context)!;
    // Only ask when there is work to lose. An empty project is not work.
    if (widget.service.tracks.isNotEmpty) {
      final ok = await _confirm(
        title: l10n.projectOpen,
        message: l10n.projectOpenConfirm(saved.name),
      );
      if (ok != true) return;
    }
    if (!mounted) return;
    final project = await widget.store.open(saved.name);
    if (!mounted) return;
    if (project == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.projectOpenFailed(saved.name))),
      );
      return;
    }
    widget.service.project = project.copyWith(name: saved.name);
    Navigator.pop(context, saved.name);
  }

  Future<void> _delete(SavedProject saved) async {
    final l10n = AppLocalizations.of(context)!;
    final ok = await _confirm(
      title: l10n.projectDelete,
      message: l10n.projectDeleteConfirm(saved.name),
    );
    if (ok != true) return;
    if (!mounted) return;
    await widget.store.delete(saved.name);
    await _refresh();
  }

  Future<void> _rename(SavedProject saved) async {
    final l10n = AppLocalizations.of(context)!;
    final name = await _askForName(
      title: l10n.projectRename,
      initial: saved.name,
    );
    if (name == null || !mounted) return;
    final ok = await widget.store.rename(saved.name, name);
    if (!mounted) return;
    if (!ok) {
      // The store refuses a name that is already taken rather than silently
      // replacing that save; say so instead of appearing to do nothing.
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.projectRenameFailed)),
      );
      return;
    }
    await _refresh();
  }

  /// Starts from a template. Confirms first only when there is work to lose —
  /// the same rule as opening a saved project, and for the same reason.
  Future<void> _startFrom(ProjectTemplate template, String label) async {
    final l10n = AppLocalizations.of(context)!;
    if (widget.service.tracks.isNotEmpty) {
      final ok = await _confirm(
        title: l10n.projectTemplates,
        message: l10n.projectOpenConfirm(label),
      );
      if (ok != true) return;
    }
    // `build()` per tap, never a shared instance — see the templates header.
    if (!mounted) return;
    widget.service.project = template.build();
    Navigator.pop(context, label);
  }

  /// Template names live in the ARBs, not in the template list — the list is
  /// pure Dart so it can be tested without Flutter, and a name is the one part
  /// of a template a translator needs.
  String _templateLabel(AppLocalizations l10n, String id) => switch (id) {
        'empty' => l10n.projectTemplateEmpty,
        'beat' => l10n.projectTemplateBeat,
        'band' => l10n.projectTemplateBand,
        'slow' => l10n.projectTemplateSlowBand,
        // A template added without a name still shows SOMETHING findable
        // rather than an empty row.
        _ => id,
      };

  Future<String?> _askForName({
    required String title,
    required String initial,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    _nameField.text = initial;
    final name = await showDialog<String>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(title),
        content: TextField(
          key: const Key('project-name-field'),
          controller: _nameField,
          autofocus: true,
          maxLength: 60,
          onSubmitted: (v) => Navigator.pop(dialog, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: Text(l10n.loopMixerCancel),
          ),
          TextButton(
            key: const Key('project-name-ok'),
            onPressed: () => Navigator.pop(dialog, _nameField.text),
            child: Text(l10n.loopMixerSave),
          ),
        ],
      ),
    );
    return name;
  }

  Future<bool?> _confirm({required String title, required String message}) {
    final l10n = AppLocalizations.of(context)!;
    return showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            key: const Key('project-confirm-no'),
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(l10n.loopMixerCancel),
          ),
          TextButton(
            key: const Key('project-confirm-yes'),
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(title),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SafeArea(
      top: false,
      child: FractionallySizedBox(
        heightFactor: 0.9,
        child: DefaultTabController(
          length: 6,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.projectBrowserTitle,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    FilledButton.tonalIcon(
                      key: const Key('project-save'),
                      onPressed: () => _run(_saveCurrent),
                      icon: const Icon(Icons.save_outlined, size: 18),
                      label: Text(l10n.projectSave),
                    ),
                  ],
                ),
              ),
              TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                tabs: [
                  Tab(text: l10n.projectBrowser),
                  Tab(text: l10n.projectTemplates),
                  Tab(text: l10n.soundLibraryCatInstruments),
                  Tab(text: l10n.soundLibraryCatSamples),
                  Tab(text: l10n.dawSavedChains),
                  Tab(text: l10n.projectCatalog),
                ],
              ),
              // Build pages on demand. Opening a local project must never
              // fetch the catalog. Sound management cannot return a pick
              // through this sheet's String result.
              Expanded(
                child: TabBarView(
                  children: [
                    _projects(l10n),
                    _templates(l10n),
                    MyInstrumentsSheet(
                      key: const Key('browser-instruments'),
                      store: _sounds,
                      pickable: false,
                      includeBuiltIns: true,
                      instrumentsOnly: true,
                    ),
                    MyInstrumentsSheet(
                      key: const Key('browser-samples'),
                      store: _sounds,
                      pickable: false,
                      restrictToCategory: 'Samples',
                    ),
                    const FxPresetList(),
                    CatalogBrowseSheet(source: _catalog, store: _sounds),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _templates(AppLocalizations l10n) => ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: kProjectTemplates.length,
        itemBuilder: (context, i) {
          final template = kProjectTemplates[i];
          final label = _templateLabel(l10n, template.id);
          return ListTile(
            key: Key('project-template-${template.id}'),
            leading: const Icon(Icons.auto_awesome_outlined),
            title: Text(label),
            onTap: () => _startFrom(template, label),
          );
        },
      );

  Widget _projects(AppLocalizations l10n) {
    if (_saved.isEmpty) return Center(child: Text(l10n.projectNone));
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      itemCount: _saved.length,
      itemBuilder: (context, i) {
        final saved = _saved[i];
        return ListTile(
          key: Key('project-row-${saved.name}'),
          title: Text(saved.name),
          onTap: () => _run(() => _open(saved), opening: true),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                key: Key('project-rename-${saved.name}'),
                tooltip: l10n.projectRename,
                icon: const Icon(Icons.edit_outlined, size: 18),
                onPressed: () => _run(() => _rename(saved)),
              ),
              IconButton(
                key: Key('project-delete-${saved.name}'),
                tooltip: l10n.projectDelete,
                icon: const Icon(Icons.delete_outline, size: 18),
                onPressed: () => _run(() => _delete(saved)),
              ),
            ],
          ),
        );
      },
    );
  }
}
