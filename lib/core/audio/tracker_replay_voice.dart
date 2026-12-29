part of 'tracker_replayer.dart';

// --- The per-channel voice state machine -------------------------------------

/// Mutable per-channel replay state, advanced tick by tick. Public fields are the
/// trajectory the tests assert against.
/// The tracker LFO shape for vibrato/tremolo, in [-1, 1], selected by E4x/E7x:
/// 0 = sine, 1 = ramp-down (sawtooth), 2 = square. Anything else (incl. the
/// classic "random", 3) falls back to sine so the pure trajectory stays
/// deterministic for tests.
double trackerLfo(int waveform, double phase) => lfoValue(waveform, phase);

/// ProTracker's vibrato/tremolo shape in [-1, 1], as the hardware computes it —
/// i.e. in the sense that gets ADDED to the period (vibrato) or the volume
/// (tremolo).
///
/// Sine and square agree with [trackerLfo]; the RAMP does not. ProTracker's is
/// `pos < 128 ? +(i<<3) : -(255 - (i<<3))`, which traced over a whole cycle is a
/// RISING sawtooth — 0 up to +1, then a jump to −1 and back up to 0. Our
/// [lfoValue] ramp is the falling one, so reusing it here would invert E41
/// vibrato. Rare command, cheap to get right, and the kind of thing that is
/// invisible until someone's module sounds wrong.
double protrackerLfo(int waveform, double phase) {
  switch (waveform & 3) {
    case 1: // ramp — rising sawtooth in period space (a fall in PITCH)
      final t = ((phase / (2 * pi)) % 1.0 + 1.0) % 1.0;
      return t < 0.5 ? 2 * t : 2 * t - 2;
    case 2: // square — full deflection, sign flips at the half cycle
      return sin(phase) >= 0 ? 1.0 : -1.0;
    default: // sine (and 3 "random", kept deterministic)
      return sin(phase);
  }
}

/// The Rxy (retrigger + volslide) volume change for code [x], applied to volume
/// [v] on each retrigger — the classic XM table (0/8 = no change; 1–5 subtract
/// 1/2/4/8/16; 6/7 = ×⅔/×½; 9–D add 1/2/4/8/16; E/F = ×1½/×2).
int retrigVolume(int v, int x) {
  final n = switch (x) {
    1 => v - 1,
    2 => v - 2,
    3 => v - 4,
    4 => v - 8,
    5 => v - 16,
    6 => v * 2 ~/ 3,
    7 => v ~/ 2,
    9 => v + 1,
    0xA => v + 2,
    0xB => v + 4,
    0xC => v + 8,
    0xD => v + 16,
    0xE => v * 3 ~/ 2,
    0xF => v * 2,
    _ => v, // 0 and 8: no change
  };
  return n.clamp(0, kMaxVolume);
}

class ReplayVoice {
  ReplayVoice({this.profile = ReplayProfile.native});

  /// The source format's replay rules. See [ReplayProfile].
  final ReplayProfile profile;

  /// The pitch space this voice bends in — just the profile's, now.
  ///
  /// There used to be a `PORTA_PERIOD` compile-time gate applied here, the last
  /// remnant of treating the slide model as one global switch. It is gone: the
  /// choice is a per-format property, and where a genuine PREFERENCE exists
  /// (MOD/S3M, hardware vs musical) the importer resolves it into the profile
  /// from a user setting. A voice no longer consults anything global.
  PitchDomain get _domain => profile.pitch;

  /// Current base pitch as a FRACTIONAL MIDI note (porta/tone-porta move this).
  double pitch = 0;

  /// Tone-porta (3xx/5xy) target pitch — the row's note.
  double targetPitch = 0;

  /// Channel volume, 0..64 (persists across rows).
  int volume = kMaxVolume;

  /// The soft/ghost-note multiplier (TrackerCell.volume, 0..1) of the CURRENT
  /// note — applied on top of [volume] in synthesis.
  double noteVolume = 1.0;

  /// Whether a note has ever been triggered (so 3xx with no prior note starts).
  bool active = false;

  /// A key-off ended the sustain portion of the current sampled note. Additive
  /// voices retain their existing hard-stop behavior; sampled tick renderers
  /// use this state to enter the native release envelope and ordinary loop.
  bool released = false;
  bool _releasedThisRow = false;

  // Effect memory: a 0 param reuses the last non-zero param for that command.
  int _memPortaUp = 0;
  int _memPortaDown = 0;
  int _memTonePorta = 0;
  int _memVibSpeed = 0;
  int _memVibDepth = 0;
  int _memTremSpeed = 0;
  int _memTremDepth = 0;
  int _memVolSlide = 0;
  int _memRetrig = 0; // Rxy param (x = vol code, y = tick interval)
  int _memTremor = 0; // Txy param (x = on ticks, y = off ticks)

  /// Tremor's free-running gate. Ticks left in the current phase, and which
  /// phase that is. Deliberately NOT reset by a new row or a new note — the
  /// reference players keep counting for as long as the command is held, and
  /// resetting it is the bug this pair replaced.
  int _tremorTicks = 0;
  bool _tremorOn = false;

  /// FastTracker II only: a fresh note or volume event opens the gate until the
  /// counter next advances (libxmp's `TREMOR_SUPPRESS`, from FT2's own
  /// `ft2_tremor_reset.xm`). The other models never read it.
  bool _tremorSuppressed = true;

  /// A fresh note restarts tremor — **under FT2 rules only**.
  ///
  /// libxmp does this in `read_event_ft2` and nowhere else; ScreamTracker and
  /// Impulse let the counter free-run straight through a new note. Voices are
  /// reused from note to note, so without this the suppress bit would only ever
  /// apply to the first note a channel plays.
  void _retriggerTremor() {
    if (profile.tremor != TremorModel.fastTracker) return;
    _tremorTicks = 0;
    _tremorOn = false;
    _tremorSuppressed = true;
  }

  int _memPanbrelloSpeed = 0;
  int _memPanbrelloDepth = 0;

  /// Sample-start HIGH offset (S3M/IT `SAx`, [kFxSetHighOffset]): the HIGH part
  /// of the start offset a subsequent `9xx` ([kFxSampleOffset]) uses. Persists
  /// per channel (effect memory) until another `SAx` sets it; 0 = the classic
  /// `9xx` behaviour. See [sampleReadStart].
  int _highOffset = 0;
  int get highOffset => _highOffset;

  /// Sample playback DIRECTION (S3M/IT `S9E`/`S9F`, [kFxSetSoundControl]): false
  /// = forward (the default), true = backward (reverse). Persists per channel
  /// until another `S9E`/`S9F` flips it; the sample tick voices decrement the
  /// read pointer when true. A voice that never sets it is byte-identical.
  bool _playBackward = false;
  bool get playBackward => _playBackward;

  /// Pseudo-SURROUND flag (S3M/IT `S90`/`S91`, [kFxSetSoundControl]): false =
  /// off (normal panning, the default), true = on (render the note centre with
  /// the RIGHT channel phase-inverted, R = −L, in the stereo path). Persists per
  /// channel until another `S90`/`S91` toggles it. No audible effect in mono.
  bool surround = false;

  // --- Per-voice envelope TOGGLES (S3M/IT `S77`..`S7C`, [kFxSetPastNote]) ------
  // IT scopes these to the channel's currently-playing note; here that maps to
  // the per-channel [ReplayVoice] (one voice per channel in the sample tick
  // renderers), so the flags live ON the voice and persist across rows AND
  // streaming chunk boundaries with the rest of the voice state. All DEFAULT
  // enabled, so a voice that never toggles them applies every native envelope
  // exactly as before — byte-for-byte identical to the pre-S7x render.
  //
  //  • S77 → volEnvEnabled = false, S78 → true  (native VOLUME envelope)
  //  • S79 → panEnvEnabled = false, S7A → true  (native PAN envelope)
  //  • S7B → pitchEnvEnabled = false, S7C → true (native PITCH/FILTER envelope)
  //
  // When a flag is OFF the corresponding native envelope is SKIPPED for the
  // voice — the sample plays at its base volume / pan / pitch for that dimension
  // (as if the instrument carried no such envelope).
  bool volEnvEnabled = true;
  bool panEnvEnabled = true;
  bool pitchEnvEnabled = true;

  // LFO waveform select (E4x/E7x + S5x panbrello) + glissando control (E3x) —
  // persist across rows (and streaming chunks) like a real tracker's per-channel
  // control state, carried on the voice with the rest of its state.
  int _vibWave = 0;
  int _tremWave = 0;
  int _panbrelloWave =
      0; // S5x — panbrello LFO waveform (0 sine/1 saw/2 square)
  bool _glissando = false;

  // LFO phases (radians), reset on a new note.
  double _vibPhase = 0;
  double _tremPhase = 0;
  double _panbrelloPhase = 0;

  /// Restart the vibrato/tremolo LFOs for a freshly triggered note.
  ///
  /// ProTracker zeroes the LFO position on a new note UNLESS the waveform
  /// select carries bit 2 — `E44`..`E47` for vibrato, `E74`..`E77` for tremolo.
  /// That is the classic "continue through the note" flag, and it is why the
  /// waveform nibble runs 0..7 rather than 0..3: the low two bits pick the
  /// shape, bit 2 says whether to retrigger. We reset unconditionally, so a
  /// module using the continue flag got its LFO restarted on every note.
  void _retriggerLfos() {
    if ((_vibWave & 4) == 0) _vibPhase = 0;
    if ((_tremWave & 4) == 0) _tremPhase = 0;
    _panbrelloPhase = 0;
  }

  // --- IT resonant low-pass filter (initial cutoff/resonance + Zxx) ----------
  // Current filter parameters: cutoff 0..127 (127 = fully open), resonance
  // 0..127. Defaults (open, no resonance) leave the voice UNFILTERED — the
  // biquad is never built and [filterOut] returns the sample untouched, so a
  // no-filter voice is bit-for-bit identical to a filterless render.
  int filterCutoff = 127;
  int filterResonance = 0;
  bool _filterSetThisRow = false; // a Zxx set the filter on the current row
  Biquad? _lpf; // mono / left channel
  Biquad? _lpfR; // right channel of a stereo sample
  int _lpfCutoff = -1;
  int _lpfRes = -1;

  // IT filter-cutoff ENVELOPE (the instrument's third envelope when its
  // env-filter flag is set). When present it modulates the cutoff over the note
  // via [itFilterCutoffHzMod]; [filterCutoff] is the base it modulates from
  // (127 = fully open when the instrument set no initial cutoff). A voice with
  // no filter envelope leaves [_filterEnv] null → the biquad path is byte-for-
  // byte the initial-cutoff-only behaviour.
  FilterEnvelope? _filterEnv;
  bool _hasFilterEnv = false;
  int _filterEnvMod = 256; // 0..256; 256 = neutral (base cutoff)
  int _lpfEnvMod = -1; // last modifier the biquad was tuned for

  bool get _filterActive =>
      filterCutoff < 127 || filterResonance > 0 || _hasFilterEnv;

  // --- Anti-click ramps (MultiPLAY-style) ------------------------------------
  // Two per-voice smoothers that kill the two classic tracker clicks. They live
  // ON the voice, so the row-chunk streamer carries them across chunk boundaries
  // like every other voice cursor (read pointer, biquad, envelope phase).
  //
  //  • NOTE-ON SOFT-START: a freshly (re)triggered voice ramps its first
  //    [softStartSamples] OUTPUT samples 0→1 linearly, so a note that starts
  //    mid-waveform fades in instead of stepping from silence to a non-zero
  //    sample. Mirrors MultiPLAY `SOFT_START_SAMPLES 10`
  //    (../MultiPLAY/src/sample_builtintype.h:402). Only armed on a REAL trigger
  //    (see [armSoftStart]) — never on a tone-porta tie / volume-column change.
  //
  //  • HARD-CUT RESIDUE TAIL: an instant note cut (ECx) drops the sample voice's
  //    output to 0 in one step — a click. Instead, on a cut we decay the LAST
  //    emitted value (plus its slope) by [residueFade] each subsequent sample —
  //    a tiny smoothing tail, not an audible note. Mirrors MultiPLAY
  //    `residue`/`RESIDUE_FADE 0.93` (../MultiPLAY/src/channel.cc:180-186,600-620).
  static const int softStartSamples = 10; // MultiPLAY SOFT_START_SAMPLES
  static const double residueFade = 0.93; // MultiPLAY RESIDUE_FADE
  int _softStart = 0; // OUTPUT samples still remaining in the 0→1 ramp
  double _resL = 0.0; // residue tail state (mono / left)
  double _resR = 0.0; // residue tail state (right)
  double _resSlopeL = 0.0; // last per-sample delta (mono / left)
  double _resSlopeR = 0.0; // last per-sample delta (right)

  /// ECx note-cut is silencing the voice on the CURRENT tick (set by [tick]).
  bool noteCut = false;

  /// Arm the note-on soft-start on a REAL (re)trigger. Clears any residue tail
  /// (a new note supersedes the old one's decay). Called from the sample tick
  /// renderers everywhere they (re)seed the read pointer.
  void armSoftStart() {
    _softStart = softStartSamples;
    _resL = 0;
    _resR = 0;
    _resSlopeL = 0;
    _resSlopeR = 0;
  }

  /// The soft-start gain for the CURRENT output sample, advancing the ramp by
  /// one sample. Returns 1.0 once the ramp is done (the common case). Rises
  /// 0 → 1 over [softStartSamples] samples (first sample exactly 0.0).
  double softStartGain() {
    if (_softStart <= 0) return 1.0;
    final g = (softStartSamples - _softStart) / softStartSamples;
    _softStart--;
    return g;
  }

  /// Feed one finished MONO/left output value [v] to the residue tracker (so a
  /// later hard cut can decay from it) and return it unchanged.
  double keepResidue(double v) {
    _resSlopeL = v - _resL;
    _resL = v;
    return v;
  }

  /// Feed one finished STEREO output pair to the residue tracker. The inputs are
  /// the finished per-channel output (the caller uses them directly), so this is
  /// void — returning a record here would heap-allocate per sample in the hot
  /// streaming loop.
  void keepResidueStereo(double l, double r) {
    _resSlopeL = l - _resL;
    _resSlopeR = r - _resR;
    _resL = l;
    _resR = r;
  }

  /// One MONO/left residue-tail sample for a hard cut: the last kept value,
  /// then decayed (value + slope) by [residueFade]. Emits a short smoothing
  /// tail instead of an instant discontinuity.
  double residueStep() {
    final out = _resL;
    _resL = (_resL + _resSlopeL) * residueFade;
    _resSlopeL *= residueFade;
    return out;
  }

  /// The most recent [residueStepStereo] outputs (avoids a per-sample record
  /// allocation in the hot loop — read after the call).
  double resOutL = 0.0;
  double resOutR = 0.0;

  /// STEREO residue-tail step for a hard cut (both channels decayed together).
  /// Writes the tail sample into [resOutL]/[resOutR] rather than returning a
  /// record, so the streaming stereo loop stays allocation-free.
  void residueStepStereo() {
    resOutL = _resL;
    resOutR = _resR;
    _resL = (_resL + _resSlopeL) * residueFade;
    _resR = (_resR + _resSlopeR) * residueFade;
    _resSlopeL *= residueFade;
    _resSlopeR *= residueFade;
  }

  // The command armed for the current row.
  int _cmd = 0;
  int _param = 0;
  bool _retriggered =
      false; // did the current row (re)trigger a note at tick 0?

  // EDx note delay: a note that triggers partway through the row.
  int? _pendingDelayTick;
  double _pendingNote = 0;
  double _pendingNoteVolume = 1.0;

  int get _exSub =>
      (_param >> 4) & 0xF; // Exy sub-command (valid when cmd == E)
  int get _exVal => _param & 0xF; // Exy value

  /// Whether a delayed note (EDx) is still waiting to trigger this row.
  bool get hasPendingNote => _pendingDelayTick != null;

  /// Whether this row starts a note (immediate trigger OR a pending delayed one)
  /// — the audio renderer computes the envelope run-length when true.
  bool get startsNoteThisRow => _retriggered || _pendingDelayTick != null;

  // Audio-only envelope bookkeeping (ignored by [traceChannel]).
  int noteStartSample = 0;
  double noteSeconds = 1.0;
  double oscPhase = 0;

  bool get _isTonePorta => _cmd == kFxTonePorta || _cmd == kFxTonePortaVolSlide;
  bool get _isVibrato => _cmd == kFxVibrato || _cmd == kFxVibratoVolSlide;
  bool get _isVolSlide =>
      _cmd == kFxVolumeSlide ||
      _cmd == kFxTonePortaVolSlide ||
      _cmd == kFxVibratoVolSlide;
  bool get _isArpeggio => _cmd == kFxArpeggio && _param != 0;

  /// Whether [cell] would (re)trigger the note — a pitched cell that is NOT a
  /// tone-porta continuation.
  static bool triggers(TrackerCell cell) =>
      cell.midi != null &&
      cell.fxCmd != kFxTonePorta &&
      cell.fxCmd != kFxTonePortaVolSlide;

  /// Arm the voice's filter from an instrument's INITIAL cutoff/resonance at a
  /// note (re)trigger. A Zxx on the same row wins ([_filterSetThisRow]); otherwise
  /// the instrument default replaces the current filter. The biquad memory is
  /// always cleared — a new note starts the filter fresh (like a fresh sample
  /// read-pointer). [instCutoff] < 0 means the instrument has no filter → open.
  void armFilterOnTrigger(
    int instCutoff,
    int instResonance, [
    FilterEnvelope? filterEnv,
  ]) {
    if (!_filterSetThisRow) {
      filterCutoff = (instCutoff < 0 || instCutoff > 127) ? 127 : instCutoff;
      filterResonance = instResonance.clamp(0, 127);
    }
    // The filter envelope re-arms fresh at each note trigger (evaluated from the
    // note onset like the volume/pitch envelopes). A Zxx cutoff set on the row
    // still wins for the BASE cutoff; the envelope modulates around it.
    _filterEnv = filterEnv;
    _hasFilterEnv = filterEnv != null;
    _filterEnvMod = 256;
    _lpfEnvMod = -1;
    _lpf?.reset();
    _lpfR?.reset();
    _lpfCutoff = -1;
    _lpfRes = -1;
  }

  /// Evaluate the filter-cutoff envelope at [ms] since the note onset and update
  /// the current modifier. No-op (and byte-identical) when the voice has no
  /// filter envelope. Call once per sample, before [filterOut].
  void updateFilterEnv(double ms) {
    final env = _filterEnv;
    if (env == null) return;
    final v = env.valueAt(ms, released: released); // 0..64
    _filterEnvMod = (v * 4.0).round().clamp(0, 256);
  }

  /// Runs one sample through the voice's (mono/left) resonant low-pass. A no-op
  /// pass-through (returns [x] unchanged, no biquad allocated) when the voice is
  /// unfiltered — the guarantee that a filterless voice is bit-identical.
  double filterOut(double x) => _filter(x, false);

  /// The right-channel counterpart for a stereo sample (its own biquad state).
  double filterOutRight(double x) => _filter(x, true);

  double _filter(double x, bool right) {
    if (!_filterActive) return x;
    // A filter ENVELOPE modulates the corner frequency per sample; retune on any
    // change of the (quantised 0..256) modifier as well as cutoff/resonance. The
    // no-envelope path is left byte-for-byte unchanged (same [itFilterCutoffHz]).
    if (_hasFilterEnv) {
      if (_lpf == null || _lpfRes != filterResonance) {
        final f = itFilterCutoffHzMod(filterCutoff, _filterEnvMod);
        final q = itFilterResonanceQ(filterResonance);
        _lpf = Biquad(
          BiquadKind.lowpass,
          freq: f,
          sampleRate: kSampleRate.toDouble(),
          q: q,
        );
        _lpfR = Biquad(
          BiquadKind.lowpass,
          freq: f,
          sampleRate: kSampleRate.toDouble(),
          q: q,
        );
        _lpfCutoff = filterCutoff;
        _lpfRes = filterResonance;
        _lpfEnvMod = _filterEnvMod;
      } else if (_lpfCutoff != filterCutoff || _lpfEnvMod != _filterEnvMod) {
        final f = itFilterCutoffHzMod(filterCutoff, _filterEnvMod);
        _lpf!.setFreq(f);
        _lpfR!.setFreq(f);
        _lpfCutoff = filterCutoff;
        _lpfEnvMod = _filterEnvMod;
      }
      return right ? _lpfR!.process(x) : _lpf!.process(x);
    }
    // (Re)build on a resonance change (Q is fixed at construction); retune in
    // place on a cutoff change (preserves memory → click-free sweeps).
    if (_lpfRes != filterResonance) {
      final f = itFilterCutoffHz(filterCutoff);
      final q = itFilterResonanceQ(filterResonance);
      _lpf = Biquad(
        BiquadKind.lowpass,
        freq: f,
        sampleRate: kSampleRate.toDouble(),
        q: q,
      );
      _lpfR = Biquad(
        BiquadKind.lowpass,
        freq: f,
        sampleRate: kSampleRate.toDouble(),
        q: q,
      );
      _lpfCutoff = filterCutoff;
      _lpfRes = filterResonance;
    } else if (_lpfCutoff != filterCutoff) {
      final f = itFilterCutoffHz(filterCutoff);
      _lpf!.setFreq(f);
      _lpfR!.setFreq(f);
      _lpfCutoff = filterCutoff;
    }
    return right ? _lpfR!.process(x) : _lpf!.process(x);
  }

  /// Arm the row: parse the cell, (re)trigger the note if pitched, set the target
  /// for tone-porta, load the volume for Cxx, and fill effect memory. Call once
  /// at tick 0.
  void armRow(TrackerCell cell) {
    _cmd = cell.fxCmd;
    _param = cell.fxParam;
    _retriggered = false;
    _releasedThisRow = false;
    _pendingDelayTick = null;
    _filterSetThisRow = false;

    // Zxx (kFxSetFilter): Z00..Z7F set the cutoff, Z80..ZFF set the resonance.
    // A "set", applied immediately (no per-tick slide) and carried on the voice.
    if (_cmd == kFxSetFilter) {
      if (_param < 0x80) {
        filterCutoff = _param;
      } else {
        filterResonance = _param & 0x7F;
      }
      _filterSetThisRow = true;
    }

    // EDx note delay: defer the trigger to tick x instead of triggering now.
    final noteDelay =
        _cmd == kFxExtended && _exSub == kExNoteDelay && cell.midi != null;

    if (noteDelay) {
      _pendingNote = cell.midi!.toDouble();
      _pendingNoteVolume = cell.volume ?? 1.0;
      _pendingDelayTick = _exVal;
    } else if (cell.keyOff) {
      if (active) {
        released = true;
        _releasedThisRow = true;
      }
      active = false;
    } else if (cell.midi != null) {
      final m = cell.midi!.toDouble();
      if (_isTonePorta) {
        targetPitch = m;
        if (!active) {
          pitch = m;
          active = true;
          released = false;
          _retriggered = true;
          noteVolume = cell.volume ?? 1.0;
          _retriggerLfos();
          _retriggerTremor();
        }
      } else {
        pitch = m;
        targetPitch = m;
        active = true;
        released = false;
        _retriggered = true;
        noteVolume =
            profile.volumeColumnIsChannelVolume ? 1.0 : (cell.volume ?? 1.0);
        // A note that names a SAMPLE restores the channel volume, exactly as
        // ProTracker reloads `n_volume` from the sample; a note without one
        // keeps whatever volume is in force. Without this, `ECx`'s persistent
        // `volume = 0` (see below) would silence the channel for the rest of
        // the song instead of just the cut note — which is what the first cut
        // of that fix did, halving the level of everything after it.
        if (cell.instrument > 0) volume = kMaxVolume;
        // …and the volume COLUMN overrides that default, so it has to land
        // after the reload rather than before it. To a tracker this column is
        // the channel volume itself — the same register `Axy`/`Dxy` slide — so
        // scaling the note instead left `volume` at 64 and a slide up began
        // already clamped. See [ReplayProfile.volumeColumnIsChannelVolume].
        if (profile.volumeColumnIsChannelVolume && cell.volume != null) {
          volume = (cell.volume! * kMaxVolume).round().clamp(0, kMaxVolume);
        }
        _retriggerLfos();
        _retriggerTremor();
      }
    } else if (cell.volume != null) {
      // A volume-column-only cell (no note) sets the RINGING note's volume — a
      // mid-note change, like a set-volume, without re-triggering. Under
      // tracker rules that is the CHANNEL volume, which is also what makes a
      // later `Axy` continue from it rather than from 64.
      if (profile.volumeColumnIsChannelVolume) {
        volume = (cell.volume! * kMaxVolume).round().clamp(0, kMaxVolume);
      } else {
        noteVolume = cell.volume!;
      }
    }

    // Arm the note-on soft-start on a REAL (re)trigger only — a tone-porta tie
    // or a volume-column change leaves [_retriggered] false, so no fade-in.
    if (_retriggered) armSoftStart();

    // Effect memory + immediate (tick-0) commands.
    switch (_cmd) {
      case kFxPortaUp:
        // ProTracker does NOT latch this: `portaUp`/`portaDown` read
        // `ch->n_cmd` directly, so a bare `100` slides by zero. Storing the
        // parameter unconditionally reproduces that and leaves the apply site
        // below unchanged, ignorant of which rule is in force.
        if (_param != 0 || !profile.latchPortaParam) _memPortaUp = _param;
      case kFxPortaDown:
        // ProTracker does NOT latch this: `portaUp`/`portaDown` read
        // `ch->n_cmd` directly, so a bare `200` slides by zero. Storing the
        // parameter unconditionally reproduces that and leaves the apply site
        // below unchanged, ignorant of which rule is in force.
        if (_param != 0 || !profile.latchPortaParam) _memPortaDown = _param;
      case kFxTonePorta:
        if (_param != 0) _memTonePorta = _param;
      case kFxVibrato:
        final x = (_param >> 4) & 0xF, y = _param & 0xF;
        if (x != 0) _memVibSpeed = x;
        if (y != 0) _memVibDepth = y;
      case kFxVibratoVolSlide:
        // 6xy = CONTINUE the vibrato (reuse the existing speed/depth memory) +
        // volume slide xy. The param is the SLIDE amount, not vib speed/depth —
        // do NOT touch the vibrato memory (would corrupt/invent vibrato).
        if (_param != 0 || !profile.latchVolSlideParam) _memVolSlide = _param;
      case kFxTremolo:
        final x = (_param >> 4) & 0xF, y = _param & 0xF;
        if (x != 0) _memTremSpeed = x;
        if (y != 0) _memTremDepth = y;
      case kFxTonePortaVolSlide:
        if (_param != 0 || !profile.latchVolSlideParam) _memVolSlide = _param;
      case kFxVolumeSlide:
        // Same rule: ProTracker's `volumeSlide` reads the row's parameter, so
        // `A00` changes nothing where XM/S3M/IT repeat the last slide.
        if (_param != 0 || !profile.latchVolSlideParam) _memVolSlide = _param;
      case kFxSetVolume:
        volume = _param.clamp(0, kMaxVolume);
      case kFxRetrigVolSlide:
        if (_param != 0) _memRetrig = _param;
      case kFxTremor:
        if (_param != 0) _memTremor = _param;
      case kFxPanbrello:
        final x = (_param >> 4) & 0xF, y = _param & 0xF;
        if (x != 0) _memPanbrelloSpeed = x;
        if (y != 0) _memPanbrelloDepth = y;
      case kFxSetPanbrelloWaveform:
        // S5x — persistent panbrello LFO waveform (0 sine/1 saw/2 square), like
        // the vibrato E4x / tremolo E7x waveform selects.
        _panbrelloWave = _param & 0xF;
      case kFxSetHighOffset:
        // SAx — SET the sample-start high-offset memory (a direct set, so a 0
        // param is meaningful — it clears it). A subsequent 9xx combines it in
        // [sampleReadStart]. Persists per channel until the next SAx.
        _highOffset = _param;
      case kFxSetSoundControl:
        // S9x sound control — the audible sub-commands set persistent per-voice
        // playback state (honoured by the sample tick voices). Others are no-ops.
        switch (_param & 0xF) {
          case 0x0: // S90 — surround OFF (normal panning)
            surround = false;
          case 0x1: // S91 — surround ON (centre, R phase-inverted)
            surround = true;
          case 0xE: // S9E — play FORWARD
            _playBackward = false;
          case 0xF: // S9F — play BACKWARD (reverse sample playback)
            _playBackward = true;
        }
      case kFxSetPastNote:
        // S7x — the PAST-NOTE actions / set-NNA (sub-nibbles 0..6) are applied
        // over the note runs by [_applyPastNoteActions] / [_setNnaOverrides] and
        // are NOT touched here. Sub-nibbles 7..C are the per-voice envelope
        // TOGGLES: set the persistent enable flag for this voice.
        switch (_param & 0xF) {
          case 0x7: // S77 — volume envelope OFF
            volEnvEnabled = false;
          case 0x8: // S78 — volume envelope ON
            volEnvEnabled = true;
          case 0x9: // S79 — pan envelope OFF
            panEnvEnabled = false;
          case 0xA: // S7A — pan envelope ON
            panEnvEnabled = true;
          case 0xB: // S7B — pitch/filter envelope OFF
            pitchEnvEnabled = false;
          case 0xC: // S7C — pitch/filter envelope ON
            pitchEnvEnabled = true;
          // 0..6 handled by the note-run passes; not a per-voice toggle.
        }
      case kFxExtended:
        // One-time (tick-0) extended commands: fine porta and fine volume.
        switch (_exSub) {
          // Through the DOMAIN, like every other slide. These two bent
          // linearly no matter what the format wanted, which is right for
          // XM/IT and wrong for MOD/S3M — so `EFx`/`FFx` measured 1.000 in IT
          // and 0.857/0.828 in S3M for the identical command, and MOD's own
          // `E1x`/`E2x` were wrong with no fixture to say so.
          //
          // A fifth slide site the PitchDomain refactor missed, because it
          // lives in the extended-command switch rather than the portamento
          // block. Worth remembering when adding the next pitch effect: if it
          // moves `pitch`, it goes through `_domain`.
          case kExFinePortaUp:
            pitch = _domain.slideUp(pitch, _exVal.toDouble());
          case kExFinePortaDown:
            pitch = _domain.slideUp(pitch, -_exVal.toDouble());
          case kExFineVolUp:
            volume = (volume + _exVal).clamp(0, kMaxVolume);
          case kExFineVolDown:
            volume = (volume - _exVal).clamp(0, kMaxVolume);
          // Persistent control state (takes effect on later vibrato/tremolo/
          // tone-porta rows):
          case kExGlissando:
            _glissando = _exVal != 0;
          case kExVibratoWaveform:
            _vibWave = _exVal;
          case kExTremoloWaveform:
            _tremWave = _exVal;
          case kExSetFinetune:
            // Nudge this note's tune: 8 = centre, each step ±1/16 semitone.
            pitch += (_exVal - 8) * kPortaSemitonesPerUnit;
        }
    }
  }

  /// True on any row that (re)triggered a note (so the audio renderer can reset
  /// the envelope). Valid after [armRow].
  bool get retriggeredThisRow => _retriggered;

  bool get releasedThisRow => _releasedThisRow;

  /// The sample read-start (in samples, BEFORE the instrument's [offsetScale])
  /// for a freshly (re)triggered note carrying [cell]. Combines the `9xx`
  /// ([kFxSampleOffset]) low/middle byte with the persistent `SAx`
  /// ([kFxSetHighOffset]) high-offset memory, per the IT/OpenMPT convention:
  ///   startSample = (highOffset << 16) | (param << 8)
  /// i.e. the `9xx` param is the middle byte (`param × 256`) and `SAx` adds the
  /// high byte (`x × 65536`). Returns 0 for a cell not carrying `9xx`. When the
  /// high-offset memory is 0 this reduces to exactly `param × 256 × offsetScale`
  /// — so a render with no preceding `SAx` is byte-identical to the classic
  /// behaviour. Valid after [armRow] (which updates the high-offset memory).
  double sampleReadStart(TrackerCell cell, double offsetScale) {
    if (cell.fxCmd != kFxSampleOffset) return 0.0;
    final start = (_highOffset << 16) | (cell.fxParam << 8);
    return start * offsetScale;
  }

  /// The read-start for a freshly (re)triggered note, honouring reverse playback
  /// (`S9F`, [playBackward]). Forward (the default) returns [fwdStart] unchanged
  /// — byte-identical. A BACKWARD voice with no `9xx` offset ([fwdStart] == 0)
  /// seeds at the sample END ([sampleLen] − 1), from which the read pointer
  /// decrements toward 0; a backward voice that DOES carry a `9xx` starts from
  /// that offset and walks down. [sampleLen] is the current sample's length.
  double reverseSeed(double fwdStart, int sampleLen) =>
      _playBackward && fwdStart == 0.0 && sampleLen > 0
          ? (sampleLen - 1).toDouble()
          : fwdStart;

  /// Advance one tick [k] (0-based within the row) and return the effective
  /// (pitch, volume0to64) to synthesize this tick. [ticksPerRow] is the row's
  /// speed. Slide-type effects act on ticks 1.. (tick 0 holds), matching classic
  /// tracker behaviour; arpeggio and the LFOs act on every tick.
  ({double pitch, double volume, double pan, bool retrigger}) tick(
    int k,
    int ticksPerRow,
  ) {
    var retrigger = false;
    noteCut = false;

    // EDx note delay: the deferred note triggers at its tick.
    if (_pendingDelayTick != null && k == _pendingDelayTick) {
      pitch = _pendingNote;
      targetPitch = _pendingNote;
      noteVolume = _pendingNoteVolume;
      active = true;
      released = false;
      retrigger = true;
      _vibPhase = 0;
      _tremPhase = 0;
      _panbrelloPhase = 0;
      _pendingDelayTick = null;
    }

    var effPitch = pitch;
    var effVol = volume.toDouble();
    var effPan = 0.0;

    // Arpeggio: cycle base / base+x / base+y each tick (does not move `pitch`).
    if (_isArpeggio) {
      final x = (_param >> 4) & 0xF, y = _param & 0xF;
      final steps = [0, x, y];
      effPitch = pitch + steps[k % 3].toDouble();
    }

    // Porta up / down: move `pitch` on ticks > 0.
    if (_cmd == kFxPortaUp && k > 0) {
      // Period DOWN raises pitch — see [slidePitchByPeriod].
      pitch = _domain.slideUp(pitch, _memPortaUp.toDouble());
      effPitch = pitch;
    } else if (_cmd == kFxPortaDown && k > 0) {
      pitch = _domain.slideUp(pitch, -_memPortaDown.toDouble());
      effPitch = pitch;
    }

    // Tone porta: slide toward the target, never overshoot. With glissando
    // (E3x) on, the OUTPUT snaps to whole semitones while the slide continues.
    if (_isTonePorta && k > 0) {
      pitch = _domain.toward(pitch, targetPitch, _memTonePorta.toDouble());
      effPitch = pitch;
    }
    if (_isTonePorta && _glissando) effPitch = effPitch.roundToDouble();

    // Vibrato: zero-mean LFO (E4x waveform); phase advances each tick.
    //
    // Tick 0 is EXCLUDED. ProTracker reads the row and triggers voices on tick
    // 0 and runs the per-tick effect handler only on ticks 1..speed-1, so the
    // note sounds at its unbent period for its first tick and the LFO neither
    // applies nor advances. Running it on tick 0 too added a tick of phase per
    // row.
    if (_isVibrato && k > 0) {
      final lfo = protrackerLfo(_vibWave, _vibPhase);
      // Both domains bend DOWN on a positive lobe; the sign and the per-domain
      // depth scaling live in [PitchDomain.vibrato]. Two branches here is
      // exactly how they came to disagree about direction.
      effPitch = _domain.vibrato(pitch, _memVibDepth, lfo);
      _vibPhase += _memVibSpeed * kVibratoRadPerSpeedUnit;
    }

    // Tremolo: zero-mean LFO (E7x waveform) on volume; same tick-0 rule.
    if (_cmd == kFxTremolo && k > 0) {
      final depth = _memTremDepth * kTremoloDepthPerUnit;
      effVol = (volume + depth * protrackerLfo(_tremWave, _tremPhase))
          .clamp(0.0, kMaxVolume + 0.0);
      _tremPhase += _memTremSpeed * kTremoloRadPerSpeedUnit;
    }

    if (_cmd == kFxPanbrello) {
      effPan = _memPanbrelloDepth *
          kPanbrelloDepthPerUnit *
          trackerLfo(_panbrelloWave, _panbrelloPhase);
      _panbrelloPhase += _memPanbrelloSpeed * kPanbrelloRadPerSpeedUnit;
    }

    // Volume slide (A / 5 / 6): move `volume` on ticks > 0.
    //
    // x-PRIORITY, not net: ProTracker/XM read the UP nibble first — a nonzero x
    // slides UP by x and IGNORES y; only when x == 0 does y slide DOWN
    // (`pt2_replayer.c` volumeSlide). `A24` is +2, not −2. Netting (`+x−y`) was a
    // bug that only ever bit the both-nibbles-set case (rare, but the hardware
    // never nets), so single-nibble slides (`Ax0`/`A0y`) are unchanged.
    if (_isVolSlide && (k > 0 || profile.volumeSlideOnTick0)) {
      final x = (_memVolSlide >> 4) & 0xF, y = _memVolSlide & 0xF;
      volume = (x > 0 ? volume + x : volume - y).clamp(0, kMaxVolume);
      if (_cmd != kFxTremolo) effVol = volume.toDouble();
    }

    // Extended per-tick commands: E9x retrigger, ECx note cut.
    if (_cmd == kFxExtended) {
      if (_exSub == kExRetrigger && _exVal > 0 && k > 0 && k % _exVal == 0) {
        retrigger = true;
        _vibPhase = 0;
        _tremPhase = 0;
        _panbrelloPhase = 0;
      } else if (_exSub == kExNoteCut && k >= _exVal) {
        // ProTracker sets the CHANNEL volume to zero (`pt2_replayer.c`
        // noteCut: `ch->n_volume = 0`), and it stays zero until a new note or
        // a volume command. Setting only the per-tick `effVol` cut the note
        // for the rest of its own row and then let it come back on the next
        // one, because `effVol` is recomputed from `volume` every tick — the
        // note rang on through rows that should have been silent, measuring
        // 3.6x the references' level (PLAN.md §6 B2).
        volume = 0;
        effVol = 0;
        noteCut = true; // hard cut → emit a residue tail, not an instant zero
      }
    }

    // Rxy: retrigger every y ticks, changing volume by code x each time.
    if (_cmd == kFxRetrigVolSlide) {
      final y = _memRetrig & 0xF;
      if (y > 0 && k > 0 && k % y == 0) {
        retrigger = true;
        _vibPhase = 0;
        _tremPhase = 0;
        _panbrelloPhase = 0;
        volume = retrigVolume(volume, (_memRetrig >> 4) & 0xF);
        effVol = volume.toDouble();
      }
    }

    // Ixy/Txy tremor: the note pulses ON for x ticks then OFF for y, repeating.
    //
    // The counter is PERSISTENT and free-runs across rows — it is not a position
    // within the row. This used to be `k % (x + y)`, which restarts the cycle
    // every row and is only right when the cycle happens to divide the speed.
    // `I32` at speed 6 does not: the reference players hold a steady 3-on/2-off
    // (envelope correlation 1.00 with each other) and we read 0.33 against them.
    //
    // See [ReplayProfile.ft2Tremor] for the two FastTracker II differences.
    if (_cmd == kFxTremor) {
      var x = (_memTremor >> 4) & 0xF, y = _memTremor & 0xF;
      switch (profile.tremor) {
        case TremorModel.screamTracker:
          // ST3 counts one MORE tick in each phase than the parameter says.
          x += 1;
          y += 1;
        case TremorModel.impulse:
          // A zero nibble is one tick, so `I30` pulses rather than staying open.
          if (x == 0) x = 1;
          if (y == 0) y = 1;
        case TremorModel.fastTracker:
          break; // FT2 takes a zero nibble literally.
      }
      if (profile.tremor == TremorModel.fastTracker) {
        // FT2 advances on ticks 1.. only, and the note plays regardless while
        // the gate is suppressed by a fresh note or volume event. Those two
        // together are what make the period irregular — see [TremorModel].
        if (k > 0) {
          _tremorSuppressed = false;
          if (_tremorTicks == 0) {
            _tremorOn = !_tremorOn;
            _tremorTicks = _tremorOn ? x : y;
          } else {
            _tremorTicks--;
          }
        }
        if (!_tremorOn && !_tremorSuppressed) effVol = 0;
      } else {
        // ST3/IT: advance every tick, and read the gate AFTER the step.
        if (_tremorTicks <= 0) {
          _tremorOn = !_tremorOn;
          _tremorTicks = _tremorOn ? x : y;
        }
        _tremorTicks--;
        if (!_tremorOn) effVol = 0; // in the OFF phase
      }
    }

    // A per-tick retrigger (EDx delayed note, E9x / Rxy) is a real trigger too —
    // fade it in with the soft-start ramp, like a fresh note.
    if (retrigger) armSoftStart();

    return (
      pitch: effPitch,
      volume: effVol,
      pan: effPan,
      retrigger: retrigger,
    );
  }
}

// --- Trajectory trace (pure, for tests) --------------------------------------

/// The per-tick effective (pitch, volume) trajectory of one channel — the pure
/// state-machine output with no audio, for trajectory tests. `pitch[r][k]` is the
/// fractional-MIDI pitch synthesized at row r, tick k; `volume[r][k]` is 0..64.
class ChannelTrace {
  ChannelTrace(this.pitch, this.volume, this.retrigger);

  final List<List<double>> pitch;
  final List<List<double>> volume;

  /// Whether the note (re)triggered at row [r], tick [k] — for EDx note delay
  /// and E9x retrigger, which don't otherwise change pitch/volume.
  final List<List<bool>> retrigger;

  /// The effective pitch at row [r], tick [k].
  double pitchAt(int r, int k) => pitch[r][k];

  /// The effective volume (0..64) at row [r], tick [k].
  double volumeAt(int r, int k) => volume[r][k];

  /// Whether row [r], tick [k] (re)triggered the note.
  bool retriggerAt(int r, int k) => retrigger[r][k];
}

/// Runs the voice state machine over [cells] and returns the per-tick
/// (pitch, volume) trajectory — no audio. The correctness anchor for phase 2.
ChannelTrace traceChannel(
  List<TrackerCell> cells, {
  int ticksPerRow = kDefaultTicksPerRow,
  ReplayProfile profile = ReplayProfile.native,
}) {
  // Defaults to [ReplayProfile.native] — our own authoring rules — so every
  // existing caller is unaffected. Pass a tracker's profile to trace what a
  // MOD/XM/S3M/IT would do.
  final voice = ReplayVoice(profile: profile);
  final pitch = <List<double>>[];
  final volume = <List<double>>[];
  final retrigger = <List<bool>>[];
  for (final cell in cells) {
    voice.armRow(cell);
    final rowPitch = <double>[];
    final rowVol = <double>[];
    final rowRetrig = <bool>[];
    for (var k = 0; k < ticksPerRow; k++) {
      final s = voice.tick(k, ticksPerRow);
      rowPitch.add(s.pitch);
      rowVol.add(s.volume);
      rowRetrig.add(s.retrigger);
    }
    pitch.add(rowPitch);
    volume.add(rowVol);
    retrigger.add(rowRetrig);
  }
  return ChannelTrace(pitch, volume, retrigger);
}
