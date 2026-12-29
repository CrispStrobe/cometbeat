import 'dart:typed_data';

import 'package:comet_beat/core/audio/sf2/sf2.dart';
import 'package:comet_beat/core/audio/synth.dart'
    show Instrument, midiToFrequency;
import 'package:comet_beat/core/audio/tracker_engine.dart';
import 'package:comet_beat/core/harmony/band_playback.dart';
import 'package:comet_beat/core/harmony/band_streamer.dart';
import 'package:comet_beat/core/harmony/band_voice.dart';
import 'package:comet_beat/core/harmony/chart.dart';
import 'package:comet_beat/core/harmony/chart_render_cache.dart';
import 'package:comet_beat/core/harmony/chart_text.dart';
import 'package:comet_beat/core/harmony/form_realizer.dart';
import 'package:comet_beat/core/harmony/style_library.dart';
import 'package:flutter_test/flutter_test.dart';

import 'sf2_fixture.dart';

/// BB-T1 — the band a window at a time.
///
/// The load-bearing assertion is the first: windows laid end to end are
/// `renderBand`'s samples exactly. Everything else (seams, levels, caching)
/// rests on it.
const _rate = 8000;

Chart _chart(String text) => parseChartText(text).chart;

const _blues = 'tempo: 132\n[A]\n| C7 | F7 | C7 | C7 |\n'
    '| F7 | F7 | C7 | C7 |\n| G7 | F7 | C7 | G7 |';

BandPlan _plan(
  Chart chart, {
  String style = 'straight',
  int choruses = 1,
  bool humanize = true,
}) =>
    planBand(
      chart,
      style: styleFor(style),
      form: FormOptions(choruses: choruses),
      humanize: humanize,
    )!;

/// The whole-piece PCM `renderBand` produces (the WAV minus its header).
Int16List _whole(Chart chart, {String style = 'straight', int choruses = 1}) {
  final wav = renderBand(
    chart,
    style: styleFor(style),
    form: FormOptions(choruses: choruses),
    sampleRate: _rate,
  )!
      .wav;
  return Int16List.fromList(
    ByteData.sublistView(wav, 44).buffer.asInt16List(wav.offsetInBytes + 44),
  );
}

Int16List _windowed(
  Chart chart, {
  String style = 'straight',
  int choruses = 1,
  int barsPerWindow = 4,
  ChartRenderCache? cache,
}) {
  final band = prepareBand(
    _plan(chart, style: style, choruses: choruses),
    barsPerWindow: barsPerWindow,
    sampleRate: _rate,
  );
  final out = <int>[];
  for (var i = 0; i < band.windows.length; i++) {
    final stems =
        cache == null ? renderWindowStems(band, i) : cache.stems(band, i);
    out.addAll(mixWindow(band, stems));
  }
  return Int16List.fromList(out);
}

void main() {
  group('windows are an exact crop of the whole render', () {
    for (final style in ['straight', 'swing', 'bossa']) {
      test('$style, two choruses', () {
        final chart = _chart(_blues);
        final whole = _whole(chart, style: style, choruses: 2);
        final windowed = _windowed(chart, style: style, choruses: 2);
        expect(windowed.length, whole.length);
        expect(windowed, whole, reason: 'every sample, seams included');
      });
    }

    test('any window size, including one bar', () {
      final chart = _chart(_blues);
      final whole = _whole(chart);
      for (final bars in [1, 3, 5, 100]) {
        expect(_windowed(chart, barsPerWindow: bars), whole, reason: '$bars');
      }
    });
  });

  test('every built-in comp and bass pairing matches a whole render', () {
    final chart = _chart('tempo: 132\n[A]\n| C7 | F7 |');
    final plan = _plan(chart);
    final cache = ChartRenderCache(sampleRate: _rate);
    final keys = <String>{};
    for (final comp in Instrument.values) {
      for (final bass in Instrument.values) {
        final wav = renderBand(
          chart,
          style: styleFor('straight'),
          sampleRate: _rate,
          compInstrument: comp,
          bassInstrument: bass,
        )!
            .wav;
        final band = prepareBand(
          plan,
          barsPerWindow: 1,
          sampleRate: _rate,
          compInstrument: comp,
          bassInstrument: bass,
          segmentCache: cache.segments,
        );
        final pairing = '${comp.name} / ${bass.name}';
        expect(keys.add(windowKey(band, 1)), isTrue, reason: pairing);
        final out = <int>[
          for (var i = 0; i < band.windows.length; i++)
            ...mixWindow(band, cache.stems(band, i)),
        ];
        expect(out, Int16List.sublistView(wav, 44), reason: pairing);
      }
    }
  });

  group('registry voices', () {
    final chart = _chart('tempo: 179\n[A]\n| C7 | F7 |');
    const form = FormOptions(countIn: false, ending: false);
    final plan = planBand(chart, style: styleFor('straight'), form: form)!;

    void compare(BandVoice comp, BandVoice bass, int rate) {
      final wav = renderBand(
        chart,
        style: styleFor('straight'),
        form: form,
        sampleRate: rate,
        compVoice: comp,
        bassVoice: bass,
      )!
          .wav;
      final band = prepareBand(
        plan,
        barsPerWindow: 1,
        sampleRate: rate,
        compVoice: comp,
        bassVoice: bass,
      );
      expect(band.compPeak, greaterThan(0));
      expect(band.bassPeak, greaterThan(0));
      final out = <int>[
        for (var i = 0; i < band.windows.length; i++)
          ...mixWindow(band, renderWindowStems(band, i)),
      ];
      expect(out, Int16List.sublistView(wav, 44));
    }

    for (final option in kTrackerInstruments) {
      test('${option.id} in both roles matches the whole render', () {
        final voice = BandVoice.builtIn(option.id);
        expect(voice.id, option.id);
        compare(voice, voice, _rate);
      });
    }

    BandVoice bank(double sign) => BandVoice.library(
          'lib:test',
          MultiSampleInstrument('shared name', {
            40: SampleInstrument(
              'low',
              Float64List.fromList(
                List.generate(2048, (i) => sign * (i % 37 - 18) / 18),
              ),
            ),
            72: SampleInstrument(
              'high',
              Float64List.fromList(
                List.generate(2048, (i) => sign * (i % 17 - 8) / 8),
              ),
            ),
          }),
        );

    test('bank revisions invalidate both segment and window caches', () {
      final cache = ChartRenderCache(sampleRate: _rate);
      PreparedBand prepare(BandVoice v) => prepareBand(
            plan,
            sampleRate: _rate,
            barsPerWindow: 1,
            compVoice: v,
            segmentCache: cache.segments,
          );
      final first = bank(1);
      final a = prepare(first);
      final old = cache.stems(a, 0);
      expect(cache.stems(prepare(first), 0), same(old));
      final b = prepare(bank(-1));
      expect(cache.has(b, 0), isFalse);
      final fresh = cache.stems(b, 0);
      expect(fresh.comp, isNot(old.comp));
      expect(fresh.comp, old.comp.map((x) => -x).toList());
      expect(fresh.bass, old.bass);
    });

    test('sampled and procedural voices are exact at the engine rate', () {
      compare(bank(1), BandVoice.builtIn('pluckBass'), 44100);
      compare(BandVoice.builtIn('ePiano'), bank(1), 44100);
    });

    test('a SoundFont window keeps both carried and newly struck zones',
        () async {
      final sf = Sf2SoundFont.parse(
        twoZoneSf2(sineI16(100000, 110), sineI16(8000, 40)),
      );
      final inst = sf2InstrumentFromPreset(sf, sf.presets.single, id: 'split');
      final voice = BandVoice.library('lib:split', inst);
      compare(voice, voice, _rate);
      final crossing = BandPlan(
        bars: plan.bars,
        totalMs: plan.totalMs,
        beatMs: plan.beatMs,
        comp: [
          (freqs: [midiToFrequency(48)], ms: plan.bars.first.durationMs + 100),
          (freqs: [midiToFrequency(72)], ms: 200),
        ],
        bass: const [],
        drumHits: const [],
        drumGains: const [],
      );
      final band = prepareBand(
        crossing,
        barsPerWindow: 1,
        sampleRate: _rate,
        compVoice: voice,
      );
      for (final part in WindowPart.values) {
        final expected = renderWindowStems(band, 1, part: part);
        expect(expected.comp.any((v) => v != 0), isTrue, reason: part.name);
        final actual = await renderWindowInIsolate(band, 1, part: part);
        expect(actual.comp, expected.comp);
      }
    });

    test('a bank survives preparation and window rendering in isolates',
        () async {
      final voice = bank(1);
      final band = (await prepareBandInIsolate(
        chart,
        style: styleFor('straight'),
        form: form,
        sampleRate: _rate,
        barsPerWindow: 1,
        bassVoice: voice,
      ))!;
      final local = prepareBand(
        plan,
        sampleRate: _rate,
        barsPerWindow: 1,
        bassVoice: voice,
      );
      expect(windowKey(band, 1), windowKey(local, 1));
      final result = await renderWindowInIsolate(band, 1);
      expect(result.bass, renderWindowStems(local, 1).bass);
    });
  });

  test('the window byte budget evicts least recently used stems', () {
    final band = prepareBand(_plan(_chart(_blues)), sampleRate: _rate);
    BandStems stems(int n) =>
        BandStems(Float64List(n), Float64List(n), Float64List(n));
    final small = stems(2);
    final cache = ChartRenderCache(maxWindowBytes: small.bytes * 2);
    cache.store(band, 0, small);
    cache.store(band, 1, stems(2));
    cache.store(band, 1, stems(2));
    expect(cache.windowBytes, 96);
    expect(cache.lookup(band, 0), same(small));
    cache.store(band, 2, stems(2));
    expect(cache.has(band, 1), isFalse);
    expect(cache.has(band, 0), isTrue);
    final oversized = stems(5);
    expect(cache.store(band, 3, oversized), same(oversized));
    expect(cache.has(band, 3), isFalse);
    expect(cache.windowBytes, 96);
    cache.store(band, 1, stems(4));
    expect(cache.has(band, 0), isFalse);
    expect(cache.has(band, 2), isFalse);
    expect(cache.windowBytes, 96);
    cache.clear();
    expect(cache.windowBytes, 0);
  });

  test('windows tile the piece on bar lines', () {
    final band = prepareBand(_plan(_chart(_blues)), sampleRate: _rate);
    expect(band.windows.first.startSample, 0);
    expect(band.windows.last.endSample, band.totalSamples);
    for (var i = 1; i < band.windows.length; i++) {
      expect(band.windows[i].startSample, band.windows[i - 1].endSample);
      expect(band.windows[i].firstBar, band.windows[i - 1].endBar);
    }
    expect(band.windowAt(0), 0);
    expect(band.windowAt(band.totalSamples + 99), band.windows.length - 1);
  });

  test('muting a role is a re-mix: the cached stems are reused', () {
    final cache = ChartRenderCache(sampleRate: _rate);
    final band = prepareBand(_plan(_chart(_blues)), sampleRate: _rate);
    final full = mixWindow(band, cache.stems(band, 1));
    final noDrums = mixWindow(
      band,
      cache.stems(band, 1),
      mix: const BandMix(drums: 0),
    );
    expect(cache.renders, 1);
    expect(cache.hits, 1);
    expect(noDrums, isNot(full));
  });

  group('the cache re-renders only what changed', () {
    test('playing an unchanged chart again renders nothing', () {
      // Re-planning is cheap and deterministic, so the second Play finds every
      // window. (Repeated choruses do NOT share windows: bar lines fall on
      // fractional milliseconds, so each bar's events sit a sample or two
      // differently against its window — and exactness keeps them there.)
      final cache = ChartRenderCache(sampleRate: _rate);
      for (var pass = 0; pass < 2; pass++) {
        final band = cache.prepare(_plan(_chart(_blues), choruses: 2));
        for (var i = 0; i < band.windows.length; i++) {
          cache.stems(band, i);
        }
        if (pass == 0) expect(cache.hits, 0);
      }
      expect(cache.hits, cache.renders);
    });

    test('a one-chord edit late in a long chart re-renders near the edit', () {
      // 96 bars: eight choruses of the blues as one long section.
      const chorus = [
        'C7',
        'F7',
        'C7',
        'C7',
        'F7',
        'F7',
        'C7',
        'C7',
        'G7',
        'F7',
        'C7',
        'G7',
      ];
      String text(List<String> chords) {
        final rows = [
          for (var i = 0; i < chords.length; i += 4)
            '| ${chords.sublist(i, i + 4).join(' | ')} |',
        ];
        return 'tempo: 132\n[A]\n${rows.join('\n')}';
      }

      final chords = [for (var c = 0; c < 8; c++) ...chorus];
      final long = _chart(text(chords));
      expect(long.sections.single.bars, hasLength(96));
      final cache = ChartRenderCache(sampleRate: _rate);
      final before = cache.prepare(_plan(long));
      for (var i = 0; i < before.windows.length; i++) {
        cache.stems(before, i);
      }

      // Bar 40 (index 39) becomes an A♭7.
      final edited = _chart(text([...chords]..[39] = 'Ab7'));
      final after = cache.prepare(_plan(edited));
      final rendered = cache.renders;
      for (var i = 0; i < after.windows.length; i++) {
        cache.stems(after, i);
      }
      final windowOfEdit = after.windows.indexWhere(
        (w) =>
            w.firstBar <= 39 + _leadIn(after) && 39 + _leadIn(after) < w.endBar,
      );
      expect(windowOfEdit, isNonNegative);
      expect(
        cache.renders - rendered,
        lessThanOrEqualTo(2),
        reason: 'the edited window, and at most its neighbour',
      );
      // And what was rendered is still exact.
      expect(_windowed(edited, cache: cache), _whole(edited));
    });
  });
}

/// Bars the form puts before the chart's first bar (a count-in).
int _leadIn(PreparedBand band) =>
    band.plan.bars.indexWhere((b) => b.bar.sourceBar != null);
