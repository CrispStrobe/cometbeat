import 'package:comet_beat/features/games/note_reading/note_names.dart';
import 'package:comet_beat/features/workshop/model/score_document.dart';
import 'package:comet_beat/l10n/app_localizations.dart';
import 'package:crisp_notation/crisp_notation.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';

typedef FingeringEdit = ({
  Map<String, List<int?>> digits,
  bool addStrings,
  bool addBows,
});

/// Review a suggested part or edit just the selected notes in the inspector.
/// The draft stays local until Apply. Previously fingered notes start unchecked.
class FingeringDialog extends StatefulWidget {
  const FingeringDialog({
    super.key,
    required this.notes,
    required this.partName,
    required this.voice,
    required this.score,
    required this.suggestions,
  });

  final List<EditorElement> notes;
  final String partName;
  final int voice;
  final Score score;
  final FingeringSuggestions? suggestions;

  @override
  State<FingeringDialog> createState() => _FingeringDialogState();
}

class _FingeringDialogState extends State<FingeringDialog> {
  static const _unmarked = -2;
  final _draft = <String, List<int?>>{};
  final _included = <String>{};
  final _bars = <String, int>{};
  bool _strings = true;
  bool _bows = true;

  bool get _manual => widget.suggestions == null;

  @override
  void initState() {
    super.initState();
    for (final (i, bar) in widget.score.measures.indexed) {
      for (final e in bar.voiceAt(widget.voice)) {
        if (e.id case final id?) _bars[id] = i + 1;
      }
    }
    for (final note in widget.notes) {
      final values = widget.suggestions?.digits[note.id] ?? note.fingersByPitch;
      _draft[note.id] = [
        for (var i = 0; i < note.pitches.length; i++)
          i < values.length ? values[i] : null,
      ];
      if (_manual ? widget.notes.length == 1 : note.fingerings.isEmpty) {
        _included.add(note.id);
      }
    }
  }

  void _finish({bool clear = false}) {
    final digits = <String, List<int?>>{
      for (final id in _included) id: clear ? <int?>[] : _draft[id]!,
    };
    Navigator.of(context).pop<FingeringEdit>(
      (digits: digits, addStrings: _strings, addBows: _bows),
    );
  }

  String _digit(int n) => n == kFingeringThumb ? 'T' : '$n';

  Widget _row(AppLocalizations l10n, int index) {
    final note = widget.notes[index];
    final id = note.id;
    final draft = _draft[id]!;
    final selected = _included.contains(id);
    final bar = _bars[id];
    final unchanged = listEquals(draft, widget.suggestions?.digits[id]);
    final numeral = unchanged ? widget.suggestions?.strings[id] : null;
    final bow = widget.suggestions?.bows[id];
    final subtitle = [
      if (bar != null) l10n.workshopBrowseBar(bar),
      if (!_manual && note.fingerings.isNotEmpty)
        '${l10n.workshopCurrentFingering} ${note.fingerings.map(_digit).join(' ')}',
      if (selected && _strings && numeral != null) numeral,
      if (selected && _bows && bow != null && !note.articulations.contains(bow))
        bow == Articulation.upBow ? l10n.workshopBowUp : l10n.workshopBowDown,
    ].join(' · ');
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!_manual || widget.notes.length > 1)
          Checkbox(
            key: ValueKey('fingering-include-$index'),
            semanticLabel: '${l10n.workshopApplyFingerings} ${index + 1}',
            value: selected,
            onChanged: (value) => setState(() {
              if (value == true) {
                _included.add(id);
              } else {
                _included.remove(id);
              }
            }),
          ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
              Wrap(
                spacing: 16,
                children: [
                  for (final (i, pitch) in note.pitches.indexed)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('${noteNameFor(context, pitch.step)}'
                            '${pitch.alter > 0 ? '♯' * pitch.alter : '♭' * -pitch.alter}'
                            '${pitch.octave}  '),
                        DropdownButton<int>(
                          key: ValueKey('fingering-$index-$i'),
                          value: draft[i],
                          hint: const Text('–'),
                          items: [
                            if (note.isChord)
                              const DropdownMenuItem(
                                value: _unmarked,
                                child: Text('–'),
                              ),
                            for (final n in {
                              0,
                              1,
                              2,
                              3,
                              4,
                              5,
                              kFingeringThumb,
                              if (draft[i] case final old?) old,
                            })
                              DropdownMenuItem(
                                value: n,
                                child: Text(_digit(n)),
                              ),
                          ],
                          onChanged: (value) => setState(() {
                            draft[i] = value == _unmarked ? null : value;
                            _included.add(id);
                          }),
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final ready = _included.isNotEmpty &&
        _included.every((id) => _draft[id]!.any((n) => n != null));
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480, maxHeight: 580),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: widget.notes.length + 1,
                  separatorBuilder: (_, __) => const Divider(),
                  itemBuilder: (context, index) {
                    if (index > 0) return _row(l10n, index - 1);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _manual
                              ? l10n.workshopEditFingerings
                              : l10n.workshopReviewFingerings,
                          style: theme.textTheme.titleLarge,
                        ),
                        Text(
                          '${widget.partName} · ${l10n.workshopBrowseVoice(widget.voice + 1)}',
                        ),
                        if (!_manual) Text(l10n.workshopFingeringHint),
                        if (widget.suggestions?.skill != null)
                          Wrap(
                            spacing: 8,
                            children: [
                              FilterChip(
                                label: Text(l10n.workshopStringNumbers),
                                selected: _strings,
                                onSelected: (value) =>
                                    setState(() => _strings = value),
                              ),
                              FilterChip(
                                label: Text(l10n.workshopBowing),
                                selected: _bows,
                                onSelected: (value) =>
                                    setState(() => _bows = value),
                              ),
                            ],
                          ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              OverflowBar(
                alignment: MainAxisAlignment.end,
                spacing: 8,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      MaterialLocalizations.of(context).cancelButtonLabel,
                    ),
                  ),
                  if (_manual)
                    TextButton(
                      key: const ValueKey('fingering-clear'),
                      onPressed:
                          _included.isEmpty ? null : () => _finish(clear: true),
                      child: Text(l10n.workshopClearFingerings),
                    ),
                  FilledButton(
                    key: const ValueKey('fingering-apply'),
                    onPressed: ready ? _finish : null,
                    child: Text(
                      '${l10n.workshopApplyFingerings} (${_included.length})',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
