import 'package:comet_beat/features/workshop/model/score_accessibility.dart';
import 'package:comet_beat/l10n/app_localizations.dart';
import 'package:crisp_notation_core/crisp_notation_core.dart'
    show MultiPartScore;
import 'package:flutter/material.dart';

/// Navigate a snapshot of the score by part and written bar.
Future<void> showScoreOutline(
  BuildContext context, {
  required MultiPartScore score,
  required List<String> partNames,
  required int activePart,
}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => FractionallySizedBox(
        heightFactor: .82,
        child: _ScoreOutline(
          score: score,
          partNames: partNames,
          activePart: activePart,
        ),
      ),
    );

class _ScoreOutline extends StatefulWidget {
  const _ScoreOutline({
    required this.score,
    required this.partNames,
    required this.activePart,
  });

  final MultiPartScore score;
  final List<String> partNames;
  final int activePart;

  @override
  State<_ScoreOutline> createState() => _ScoreOutlineState();
}

class _ScoreOutlineState extends State<_ScoreOutline> {
  late int _part = widget.activePart;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final measures = widget.score.parts[_part].measures;
    final startsWithPickup = measures.isNotEmpty && measures.first.pickup;
    return SafeArea(
      top: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            title: Semantics(
              header: true,
              child: Text(l10n.workshopBrowseScore),
            ),
            trailing: IconButton(
              tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Semantics(
              label: l10n.workshopBrowsePart,
              child: DropdownButton<int>(
                key: const ValueKey('score-outline-part'),
                value: _part,
                isExpanded: true,
                items: [
                  for (var i = 0; i < widget.partNames.length; i++)
                    DropdownMenuItem(
                      value: i,
                      child: Text(
                        widget.partNames[i],
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (part) {
                  if (part != null) setState(() => _part = part);
                },
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              key: ValueKey(_part),
              itemCount: measures.length,
              itemBuilder: (_, index) {
                final measure = measures[index];
                final bar = index + (startsWithPickup ? 0 : 1);
                return ExpansionTile(
                  key: PageStorageKey((_part, index)),
                  title: Semantics(
                    header: true,
                    child: Text(
                      index == 0 && startsWithPickup
                          ? l10n.workshopPickup
                          : l10n.workshopBrowseBar(bar),
                    ),
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(24, 0, 16, 8),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var voice = 0; voice < 4; voice++)
                      if (measure.voiceAt(voice).isNotEmpty) ...[
                        Semantics(
                          header: true,
                          child: Text(l10n.workshopBrowseVoice(voice + 1)),
                        ),
                        for (final element in measure.voiceAt(voice))
                          Semantics(
                            container: true,
                            readOnly: true,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Text(describeScoreElement(l10n, element)),
                            ),
                          ),
                      ],
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
