import 'package:comet_beat/features/harmony/chart_transport.dart';
import 'package:comet_beat/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

/// The menu captures the section at opening, even if playback moves on
/// while the player is choosing how many extra passes to play.
class ChartLoopButton extends StatelessWidget {
  const ChartLoopButton({
    super.key,
    required this.transport,
    required this.onChanged,
  });

  final ChartTransport transport;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    if (transport.loop != null) {
      return IconButton(
        tooltip: l10n.chartLoopStop,
        isSelected: true,
        icon: const Icon(Icons.repeat_on),
        onPressed: () {
          transport.clearLoop();
          onChanged();
        },
      );
    }
    return PopupMenuButton<({BarLoop section, int? repeats})>(
      enabled: transport.canLoopSection,
      tooltip: l10n.chartLoopSection,
      icon: const Icon(Icons.repeat),
      itemBuilder: (_) {
        final section = transport.currentSection;
        if (section == null) return [];
        return [
          PopupMenuItem(
            value: (section: section, repeats: null),
            child: Text(l10n.chartLoopForever),
          ),
          for (final n in [1, 2, 3, 4, 8])
            PopupMenuItem(
              value: (section: section, repeats: n),
              child: Text(l10n.chartLoopRepeats(n)),
            ),
        ];
      },
      onSelected: (choice) {
        transport.repeatSection(choice.section, repeats: choice.repeats);
        onChanged();
      },
    );
  }
}
