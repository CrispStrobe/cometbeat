// "Sources & credits" — the one place attribution travels with the app: every
// work imported from an external open-music library, AND every sample in the
// library whose licence obliges crediting (CC BY / BY-SA). CC0 / public-domain
// content creates no obligation, so it isn't listed here. Tapping a credit
// opens its source URL. Fulfils the compliance-checklist requirement in
// docs/LIBRARIES_AND_TAB_SCOPING.md §1.7.

import 'package:comet_beat/core/audio/tts/neural_voice_catalog.dart';
import 'package:comet_beat/features/games/songs/user_songs_service.dart';
import 'package:comet_beat/features/library/donation.dart';
import 'package:comet_beat/features/library/music_source_credits.dart';
import 'package:comet_beat/features/sound_lab/sample_clip_store.dart';
import 'package:comet_beat/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

class AttributionScreen extends StatefulWidget {
  /// Donation config for the optional "Support the developer" tile (off by
  /// default). Injectable for tests.
  final DonationConfig donation;

  /// The "My Samples" store, whose attribution-required clips are credited
  /// alongside imported songs. Injectable for tests.
  final SampleClipStore? store;

  const AttributionScreen({
    super.key,
    this.donation = kDonation,
    this.store,
  });

  @override
  State<AttributionScreen> createState() => _AttributionScreenState();
}

/// Stateful only to hold the sample-load future.
///
/// As a `StatelessWidget` this used `FutureBuilder(future: sampleStore.load())`
/// — a NEW future on every rebuild. The screen `watch`es `UserSongsService`, so
/// it rebuilds freely, and each rebuild re-read the store from disk and reset
/// the builder to `waiting`, blanking the credits list for a frame. Loading
/// once per screen is both correct and cheaper.
///
/// ⚠️ NOT the reason a test could not see the samples section — that was the
/// `ListView` simply not having built that far (see `library_connector_test`).
/// Recorded because the inline-future shape reads like a cause and is not one.
class _AttributionScreenState extends State<AttributionScreen> {
  late final SampleClipStore _sampleStore = widget.store ?? SampleClipStore();

  /// Loaded ONCE, for this screen's lifetime.
  late final Future<List<SampleClip>> _clips = _sampleStore.load();

  void _open(String? url) {
    if (url == null) return;
    launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  // Shared files can supply arbitrary strings. Only a web address with a
  // real host can turn an imported credit into a tappable link.
  Widget _songCredit(String title, String line, String? url) {
    final uri = Uri.tryParse(url?.trim() ?? '');
    final valid = uri != null &&
        (uri.isScheme('https') || uri.isScheme('http')) &&
        uri.host.isNotEmpty &&
        uri.userInfo.isEmpty;
    return Card(
      child: ListTile(
        leading: const Icon(Icons.music_note),
        title: Text(line),
        subtitle: Text(valid ? '$title · ${uri.host}' : title),
        trailing: valid ? const Icon(Icons.open_in_new, size: 18) : null,
        onTap: valid ? () => _open(uri.toString()) : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final service = context.watch<UserSongsService>();
    final songCredits = service.songs
        .where((s) => s.attribution != null || s.credits.isNotEmpty)
        .toList();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.librarySourcesCredits)),
      bottomNavigationBar: widget.donation.isActive
          ? SafeArea(
              child: ListTile(
                leading: const Icon(Icons.local_cafe),
                title: Text(l10n.librarySupportDev),
                trailing: const Icon(Icons.open_in_new, size: 18),
                onTap: () => _open(widget.donation.url),
              ),
            )
          : null,
      body: FutureBuilder<List<SampleClip>>(
        future: _clips,
        builder: (context, snap) {
          final sampleCredits = (snap.data ?? const <SampleClip>[])
              .where((c) => c.needsAttribution)
              .toList();

          // Standing source-level credits (attribution-bearing catalogs) are
          // always shown, so browse-only users still satisfy the obligation.
          if (songCredits.isEmpty &&
              sampleCredits.isEmpty &&
              kMusicSourceCredits.isEmpty) {
            return _empty(context, l10n);
          }

          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  l10n.libraryCreditsIntro,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
              if (kMusicSourceCredits.isNotEmpty) ...[
                _sectionHeader(context, l10n.libraryCreditsMusicSources),
                for (final src in kMusicSourceCredits)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.library_music),
                      title: Text(src.name),
                      subtitle: Text(src.description),
                      isThreeLine: true,
                      trailing: const Icon(Icons.open_in_new, size: 18),
                      onTap: () => _open(src.url),
                    ),
                  ),
              ],
              // Narration voices whose licence asks for a credit (CC BY /
              // M-AILABS). Standing, like the source credits above: the
              // obligation exists whether or not a voice is downloaded.
              _sectionHeader(context, l10n.libraryCreditsVoices),
              for (final v in kNeuralVoices.where((v) => v.attribution != null))
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.record_voice_over_outlined),
                    title: Text(v.name),
                    subtitle: Text('${v.attribution!} · ${v.license}'),
                  ),
                ),
              if (songCredits.isEmpty && sampleCredits.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    l10n.libraryNoCredits,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                ),
              if (songCredits.isNotEmpty) ...[
                _sectionHeader(context, l10n.libraryCreditsSongs),
                for (final song in songCredits)
                  if (song.credits.length <= 1 && song.attribution != null)
                    _songCredit(
                      song.title,
                      song.attribution!,
                      song.sourceUrl ?? song.credits.firstOrNull?.url,
                    )
                  else
                    for (final work in song.credits)
                      _songCredit(song.title, work.creditLine, work.url),
              ],
              if (sampleCredits.isNotEmpty) ...[
                _sectionHeader(context, l10n.libraryCreditsSamples),
                for (final clip in sampleCredits)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.graphic_eq),
                      title: Text(clip.name),
                      subtitle: Text(
                        [
                          if (clip.source != null) clip.source!,
                          if (clip.license != null) clip.license!,
                        ].join(' · '),
                      ),
                      trailing: clip.sourceUrl == null
                          ? null
                          : const Icon(Icons.open_in_new, size: 18),
                      onTap: clip.sourceUrl == null
                          ? null
                          : () => _open(clip.sourceUrl),
                    ),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _sectionHeader(BuildContext context, String text) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
        child: Text(text, style: Theme.of(context).textTheme.titleSmall),
      );

  Widget _empty(BuildContext context, AppLocalizations l10n) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            l10n.libraryNoCredits,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ),
      );
}
