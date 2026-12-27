# Gloomwick SFX report

Generator: `tools/make_sfx.py` (pure Python 3, no numpy, no comments).
Run `python3 tools/make_sfx.py` to regenerate everything into `audio/`; it
prints the verification table below (parsed with the `wave` module) and exits
non-zero if any file is missing, malformed, clipping, has DC offset, or the
loop seam is not silent.

Format: RIFF/WAVE Microsoft PCM, 22050 Hz, 16-bit signed, mono. Every effect
gets a 15 Hz DC blocker, a 3-5 ms fade in/out, and peak normalisation
(0.80 default, 0.85 for short blips, 0.95 for bell/slam; a few square-based
blips sit at 0.72-0.76 so their perceived loudness matches the sine-based
sounds). Loudness column = RMS of the loudest 300 ms window.

| File | Duration | Peak | Loudness | Recipe |
|---|---|---|---|---|
| swing.wav | 0.18 s | 0.85 | -15.2 dBFS | White noise through a 2-pole low-pass sweeping 7 kHz -> 900 Hz with a 250 Hz high-pass (airy), plus a faint sine 700 -> 286 Hz glide for body. |
| hit.wav | 0.12 s | 0.85 | -13.9 dBFS | Square blip 620 -> 178 Hz (fast -1.8 octave drop, 4.5 kHz low-pass) + 6 kHz low-passed noise click + 160 -> 80 Hz sine thud. |
| hurt.wav | 0.30 s | 0.80 | -10.9 dBFS | Low-passed saw stepping Bb4 -> G4 -> Eb4 (pitch steps at 0.10 s / 0.19 s) with a slow -0.25 octave sag, 9 Hz vibrato ramped in over 50 ms, quiet sub-octave square underneath. |
| death.wav | 0.70 s | 0.76 | -9.5 dBFS | Sad descending arpeggio A4 (0.00 s) -> F4 (0.17 s) -> D4 (0.34 s, soft long tail) on low-passed square, each note doubled by a sine an octave below. |
| dash.wav | 0.15 s | 0.85 | -10.3 dBFS | Noise low-pass rising 400 Hz -> 7 kHz (200 Hz high-pass) plus a sine 320 -> 1114 Hz glide; 20 ms attack swell. |
| flare.wav | 0.50 s | 0.80 | -11.0 dBFS | Sine + quiet square sweep 420 -> 1800 Hz over 0.2 s, then a shimmering ring from 0.1 s: sines at 1760 Hz (22 Hz tremolo) and 2637 Hz (27 Hz tremolo) decaying out. |
| fizzle.wav | 0.20 s | 0.85 | -15.9 dBFS | 8 kHz sample-and-hold noise through a low-pass sweeping 4 kHz -> 1.2 kHz, plus a 220 -> 96 Hz sine "pfft" body. |
| enemy_die.wav | 0.40 s | 0.80 | -12.5 dBFS | Triangle 660 -> 218 Hz glide with 7 Hz vibrato and 16 Hz tremolo, plus a 3.2 kHz -> 700 Hz filtered-noise "mist" fading out. |
| ember.wav | 0.15 s | 0.85 | -11.3 dBFS | Two quick sine blips E6 (0.00 s, 70 ms) -> B6 (0.06 s, 90 ms), each with a quiet 2x harmonic. |
| flask.wav | 0.20 s | 0.85 | -11.5 dBFS | Two low sine glugs rising 170 -> 240 Hz (0.00 s) and 230 -> 316 Hz (0.095 s), 2x harmonic plus a tiny 1.5 kHz noise bubble each. |
| heart.wav | 0.30 s | 0.80 | -12.9 dBFS | Warm two-note chime G5 (0.00 s) -> C6 (0.12 s): sines with 2x (0.25) and sub-octave (0.2) support, exponential decay. |
| lamp_lit.wav | 0.50 s | 0.80 | -10.9 dBFS | C5 sine with soft 2x (0.3) and 3x (0.1) harmonics, an E5 added at 0.04 s for warmth, and a 5 kHz noise strike tick. |
| rest.wav | 0.60 s | 0.80 | -10.2 dBFS | Gentle two-note rest chime A4 (0.00 s) -> E5 (0.20 s), sine with a quiet 2x harmonic, 10 ms attack, long decay. |
| buy.wav | 0.20 s | 0.75 | -9.7 dBFS | Classic coin pair on low-passed square: B5 (0.00 s, 80 ms) -> E6 (0.07 s, 130 ms), short decays. |
| gate.wav | 0.80 s | 0.80 | -12.4 dBFS | Low 2-pole low-passed noise 420 -> 140 Hz with 9 Hz tremolo + 55 Hz saw (300 Hz LP) with 11 Hz tremolo for 0.6 s, then a 130 -> 37 Hz sine clunk and a 1.8 kHz -> 300 Hz noise burst at 0.55 s. |
| snuff_warning.wav | 0.60 s (loop) | 0.70 | -10.7 dBFS | Soft ominous two-tone alarm: sine beeps D4 (0.00 s) and Bb3 (0.30 s), 120 ms each, with a quiet 3x harmonic; the last 60 ms are silent so start and end are exactly zero. WAV carries an `smpl` chunk (forward loop 0 -> 13229) that Godot's default "Detect From WAV" import turns into LOOP_FORWARD. |
| soot_throw.wav | 0.15 s | 0.85 | -10.6 dBFS | Low-passed (2.2 kHz) square "poot" 230 -> 107 Hz with a 1.5 kHz -> 500 Hz noise puff. |
| hound_growl.wav | 0.45 s | 0.80 | -12.0 dBFS | Two detuned 105/108 Hz saws (1.8 kHz LP) with 24 Hz vibrato and 28/31 Hz tremolo, plus 900 -> 600 Hz noise breath with 28 Hz tremolo. |
| hound_charge.wav | 0.30 s | 0.85 | -12.9 dBFS | Two saws 170/180 Hz rising +1.2 octaves with 32 Hz vibrato and 36/39 Hz tremolo, plus a noise rush sweeping 350 Hz -> 3.5 kHz with 40 Hz tremolo. |
| slam.wav | 0.40 s | 0.95 | -13.6 dBFS | Deep sine thud 200 -> 62 Hz (-1.7 oct, 0.2 s decay) + 2.5 kHz -> 200 Hz noise impact + 8 kHz noise crack. |
| boss_roar.wav | 1.20 s | 0.80 | -11.6 dBFS | Two detuned 95/98 Hz saws (3 kHz LP) + sub-octave square, 9 Hz vibrato ramping in over 0.3 s, 14/17 Hz tremolo, plus 1.4 -> 0.9 kHz noise breath; 90 ms attack, 0.35 s release. |
| summon.wav | 0.50 s | 0.72 | -9.9 dBFS | Eerie sine 300 -> 1587 Hz glide (+2.4 oct) with 7 Hz vibrato and 11 Hz tremolo, a triangle a fifth above with 13 Hz tremolo, and a 2 kHz high-passed noise shimmer (3 -> 8 kHz) with 9 Hz tremolo. |
| bell.wav | 2.50 s | 0.95 | -10.3 dBFS | Additive victory bell on G4 (392 Hz): inharmonic partials 0.5, 1.0, 1.004 (beating), 1.2, 1.5, 2.0, 2.51, 3.0, 4.2, 5.4 with faster decay for higher partials (1.1 s down to 0.12 s), plus a 7 kHz strike noise tick. |
| menu_move.wav | 0.08 s | 0.80 | -9.2 dBFS | Low-passed square 1100 Hz with a slight +0.25 octave upward glide, 30 ms decay. |
| menu_select.wav | 0.15 s | 0.75 | -9.5 dBFS | Low-passed square confirm pair A5 (0.00 s, 70 ms) -> E6 (0.06 s, 90 ms). |
| maren_talk.wav | 0.10 s | 0.85 | -10.9 dBFS | Triangle 640 Hz with a -0.25 octave downward glide and 14 Hz vibrato (wavery, "old lady"), plus a quiet 2x sine. |
| crumble.wav | 0.50 s | 0.80 | -14.8 dBFS | Shaking stone: 18 Hz tremolo noise low-passed 1800 -> 600 Hz over a 23 Hz gravel band (900 -> 1800 Hz high-passed) and a 70 Hz sine rumble sliding down 0.2 octave. |
| crumble_break.wav | 0.60 s | 0.80 | -15.0 dBFS | 7 kHz noise crack, crumbling 2200 -> 500 Hz noise, a low splash (3000 -> 400 Hz, 200 Hz high-passed) at 0.08 s and a 220 Hz sine plop sliding down 1.6 octaves. |
| rock_push.wav | 0.30 s | 0.80 | -14.4 dBFS | Scraping noise (1400 -> 700 Hz, 31 Hz tremolo) over a 62 Hz square grind low-passed at 400 Hz, ending in a 140 Hz settle thump at 0.22 s. |
| plate.wav | 0.18 s | 0.85 | -17.6 dBFS | 5 kHz noise clack with a 240 Hz triangle thunk sliding down 1.4 octaves and a 95 Hz stone sine. |
| bridge.wav | 0.70 s | 0.80 | -14.2 dBFS | Three wooden planks (triangle 190, 150 and 112 Hz, each sliding down 0.9 octave with a 2.5 kHz noise knock at 0.00, 0.12 and 0.24 s) and a water splash at 0.28 s. |
| puff.wav | 0.45 s | 0.70 | -15.1 dBFS | Warning ring: soft whoosh (2600 -> 500 Hz noise) under a 520 Hz sine dropping 1.1 octaves. |
| tick.wav | 0.09 s | 0.60 | -16.0 dBFS | 1250 Hz square blip (6 kHz low-pass) with a 3 kHz high-passed click, for the brazier countdown. |
| wave.wav | 0.90 s | 0.80 | -11.9 dBFS | Wave horn: two low-passed saws on A2 and E3 with 7 Hz vibrato over a 120 Hz drum dropping 1.5 octaves. |

## Synthesis building blocks

- Oscillators: sine, saw, triangle, square (with duty cycle, DC-centred).
- Pitch: exponential glide over the duration (`slide` octaves, shaped by
  `slide_power`), semitone pitch steps at given times, vibrato (octaves, rate,
  ramp-in).
- Amplitude: multiplicative ADSR (linear attack, exponential decay to a sustain
  floor, linear release) and optional tremolo; one-pole low-pass per layer.
- Noise: seeded white noise, optional sample-and-hold rate, 1- or 2-pole
  low-pass and high-pass with cutoffs swept exponentially, level-normalised so
  `gain` stays a true mix ratio.

## Notes

- Act 1 brought 26 effects; Act 2 added eight (crumble, crumble_break,
  rock_push, plate, bridge, puff, tick, wave), so `audio/` holds exactly those 34
  `.wav` files and nothing else created by this tool.
- Godot writes a `<name>.wav.import` beside each file the first time the
  project is scanned; those are the engine's own metadata, not generated by
  the script (currently `compress/mode=2`, i.e. QOA — switch to
  `compress/mode=0` in the import dock if you want bit-exact PCM playback).
- Loop verified headlessly with Godot 4.7.2: loading `snuff_warning.wav`
  gives `loop_mode=1 (LOOP_FORWARD), loop_begin=0, loop_end=13229`,
  so no import tweak or code is needed for the alarm to loop.
