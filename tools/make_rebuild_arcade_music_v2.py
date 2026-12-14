"""Render the ten deluxe quick-route BGM loops.

Same seamless 16-bar/64-beat form as the first arcade set, but arranged like
the release tracks: Rhodes comping, a syncopated synth bass, expressive lead
melodies with plate reverb, sparkle arpeggios in the second half, and a
kick-pumped bus. Every station keeps its 160->186 BPM ladder and its key.
"""
from pathlib import Path
from subprocess import run
from tempfile import TemporaryDirectory
import wave

import numpy as np

from make_release_music import (
    OUT_DIR, RATE, TAU, _add_wrap, _drum_hat, _drum_kick, _drum_snare,
    _lead_note, _midi_hz, _pan, _plate_reverb_wrap, _rhodes_note,
)

# bpm, four chord voicings per station, 16-beat lead phrase (beat, midi, beats).
TRACKS = {
    "platform": (160,
        [(50, 54, 57, 61), (49, 52, 56, 61), (47, 50, 54, 59), (45, 48, 52, 57)],
        [(0.5, 74, 0.8), (1.5, 78, 0.6), (2.25, 81, 0.7), (3.0, 78, 0.9),
         (4.5, 76, 0.8), (5.5, 73, 0.6), (6.5, 74, 1.1), (8.5, 76, 0.7),
         (9.5, 78, 0.6), (10.25, 81, 0.8), (11.0, 83, 0.7), (12.5, 81, 0.8),
         (13.5, 78, 0.7), (14.5, 74, 1.0)]),
    "viaduct": (166,
        [(52, 55, 59, 66), (48, 52, 55, 59), (45, 48, 52, 59), (47, 50, 54, 57)],
        [(0.0, 76, 0.7), (0.75, 79, 0.6), (1.5, 83, 0.8), (2.5, 81, 0.7),
         (3.25, 79, 0.6), (4.0, 76, 0.8), (5.0, 74, 0.7), (6.0, 79, 1.2),
         (8.0, 81, 0.7), (8.75, 84, 0.6), (9.5, 83, 0.8), (10.5, 81, 0.7),
         (11.25, 79, 0.6), (12.0, 76, 0.8), (13.0, 74, 0.7), (14.0, 71, 1.2)]),
    "market": (170,
        [(53, 57, 60, 64), (50, 53, 57, 60), (46, 50, 53, 57), (48, 52, 55, 62)],
        [(0.5, 77, 0.8), (1.5, 81, 0.6), (2.25, 84, 0.7), (3.0, 81, 0.9),
         (4.5, 79, 0.8), (5.5, 76, 0.6), (6.5, 77, 1.1), (8.5, 79, 0.7),
         (9.5, 81, 0.6), (10.25, 84, 0.8), (11.0, 86, 0.7), (12.5, 84, 0.8),
         (13.5, 81, 0.7), (14.5, 77, 1.0)]),
    "harbor": (174,
        [(45, 48, 52, 59), (53, 57, 60, 65), (55, 59, 62, 64), (52, 55, 59, 62)],
        [(0.0, 81, 0.7), (0.75, 84, 0.6), (1.5, 88, 0.8), (2.5, 86, 0.7),
         (3.25, 84, 0.6), (4.0, 81, 0.8), (5.0, 79, 0.7), (6.0, 84, 1.2),
         (8.0, 86, 0.7), (8.75, 88, 0.6), (9.5, 90, 0.8), (10.5, 88, 0.7),
         (11.25, 86, 0.6), (12.0, 84, 0.8), (13.0, 81, 0.7), (14.0, 79, 1.2)]),
    "slope": (178,
        [(48, 52, 55, 59), (45, 48, 52, 55), (53, 57, 60, 64), (55, 59, 62, 66)],
        [(0.5, 79, 0.8), (1.5, 83, 0.6), (2.25, 86, 0.7), (3.0, 83, 0.9),
         (4.5, 81, 0.8), (5.5, 79, 0.6), (6.5, 76, 1.1), (8.5, 79, 0.7),
         (9.5, 83, 0.6), (10.25, 84, 0.8), (11.0, 81, 0.7), (12.5, 79, 0.8),
         (13.5, 76, 0.7), (14.5, 74, 1.0)]),
    "atelier": (176,
        [(55, 59, 62, 66), (52, 55, 59, 64), (48, 52, 55, 59), (50, 55, 57, 62)],
        [(0.0, 78, 0.7), (0.75, 83, 0.6), (1.5, 86, 0.8), (2.5, 84, 0.7),
         (3.25, 83, 0.6), (4.0, 79, 0.8), (5.0, 78, 0.7), (6.0, 83, 1.2),
         (8.0, 84, 0.7), (8.75, 86, 0.6), (9.5, 88, 0.8), (10.5, 86, 0.7),
         (11.25, 84, 0.6), (12.0, 83, 0.8), (13.0, 79, 0.7), (14.0, 78, 1.2)]),
    "bamboo": (180,
        [(45, 48, 52, 59), (53, 57, 60, 65), (48, 52, 55, 59), (52, 55, 59, 62)],
        [(0.5, 81, 0.8), (1.5, 84, 0.6), (2.25, 88, 0.7), (3.0, 86, 0.9),
         (4.5, 84, 0.8), (5.5, 81, 0.6), (6.5, 79, 1.1), (8.5, 81, 0.7),
         (9.5, 84, 0.6), (10.25, 86, 0.8), (11.0, 88, 0.7), (12.5, 86, 0.8),
         (13.5, 84, 0.7), (14.5, 81, 1.0)]),
    "terrace": (182,
        [(50, 53, 57, 64), (46, 50, 53, 57), (53, 57, 60, 64), (45, 49, 52, 55)],
        [(0.0, 79, 0.7), (0.75, 82, 0.6), (1.5, 86, 0.8), (2.5, 84, 0.7),
         (3.25, 82, 0.6), (4.0, 79, 0.8), (5.0, 77, 0.7), (6.0, 82, 1.2),
         (8.0, 84, 0.7), (8.75, 86, 0.6), (9.5, 89, 0.8), (10.5, 86, 0.7),
         (11.25, 84, 0.6), (12.0, 82, 0.8), (13.0, 79, 0.7), (14.0, 77, 1.2)]),
    "fog": (180,
        [(52, 55, 59, 62), (48, 52, 55, 59), (45, 48, 52, 59), (47, 50, 53, 59)],
        [(0.5, 83, 0.8), (1.5, 86, 0.6), (2.25, 90, 0.7), (3.0, 88, 0.9),
         (4.5, 86, 0.8), (5.5, 83, 0.6), (6.5, 81, 1.1), (8.5, 83, 0.7),
         (9.5, 86, 0.6), (10.25, 88, 0.8), (11.0, 90, 0.7), (12.5, 88, 0.8),
         (13.5, 86, 0.7), (14.5, 83, 1.0)]),
    "terminus": (186,
        [(54, 57, 60, 64), (50, 54, 57, 61), (52, 56, 59, 62), (49, 52, 56, 59)],
        [(0.0, 85, 0.7), (0.75, 88, 0.6), (1.5, 92, 0.8), (2.5, 90, 0.7),
         (3.25, 88, 0.6), (4.0, 85, 0.8), (5.0, 83, 0.7), (6.0, 88, 1.2),
         (8.0, 90, 0.7), (8.75, 92, 0.6), (9.5, 95, 0.8), (10.5, 92, 0.7),
         (11.25, 90, 0.6), (12.0, 88, 0.8), (13.0, 85, 0.7), (14.0, 83, 1.2)]),
}
NAMES = list(TRACKS.keys())


def bass_line(note: int, duration: float) -> np.ndarray:
    t = np.arange(round(RATE * duration)) / RATE
    phase = TAU * _midi_hz(note) * t
    reese = np.sin(phase * 1.006) - np.sin(phase * 0.994)
    body = np.tanh(1.5 * (0.78 * np.sin(phase) + 0.25 * reese + 0.32 * np.sin(2 * phase)))
    envelope = np.minimum(t / 0.006, 1.0) * np.minimum((duration - t) / 0.035, 1.0)
    return body * envelope * np.exp(-t * 1.9)


def pad_tone(freq: float, duration: float) -> np.ndarray:
    t = np.arange(round(RATE * duration)) / RATE
    sig = (0.6 * np.sin(TAU * freq * t) + 0.25 * np.sin(TAU * freq * 2.0 * t)
           + 0.10 * np.sin(TAU * freq * 3.01 * t))
    env = np.minimum(t / (duration * 0.25), 1.0) * np.minimum((duration - t) / (duration * 0.30), 1.0)
    return sig * env


def arp_pluck(freq: float, duration: float) -> np.ndarray:
    t = np.arange(round(RATE * duration)) / RATE
    sig = (np.sin(TAU * freq * t) + 0.3 * np.sin(TAU * freq * 2.0 * t)
           + 0.12 * np.sin(TAU * freq * 2.99 * t))
    return sig * np.exp(-t / (duration * 0.45)) * np.minimum(1.0, t / 0.003)


def render(bpm: int, chords: list, melody: list, station: int) -> np.ndarray:
    beat = 60.0 / bpm
    bars = 16
    length = int(round(bars * 4 * beat * RATE))
    rng = np.random.default_rng(7331 + station * 17)
    drums = np.zeros((length, 2))
    low = np.zeros((length, 2))
    keys = np.zeros((length, 2))
    lead = np.zeros((length, 2))
    kick = _drum_kick(1.0)
    snare = _drum_snare(1.0, rng)
    hat = _drum_hat(False, 1.0, rng)
    open_hat = _drum_hat(True, 1.0, rng)
    pump = np.ones(length)
    # Per-station arrangement variant so the ten loops do not feel like one
    # song transposed ten times: drum feel, bass pattern and lead treatment.
    variant = station % 5
    bass_patterns = [
        ((0.0, 0.82, 0), (1.0, 0.42, 12), (1.75, 0.65, 0), (2.5, 0.86, 0), (3.5, 0.44, 7)),
        ((0.0, 3.8, 0), (3.5, 0.45, 7)),
        ((0.0, 0.5, 0), (0.5, 0.5, 12), (1.0, 0.5, 0), (1.5, 0.5, 12),
         (2.0, 0.5, 0), (2.5, 0.5, 12), (3.0, 0.5, 0), (3.5, 0.5, 7)),
        ((0.0, 1.8, 0), (2.0, 1.8, 7)),
        tuple((i * 0.5, 0.45, 0 if i % 4 != 3 else 7) for i in range(8)),
    ]
    bass_pattern = bass_patterns[variant]
    arp_from_bar = 4 if variant == 3 else 8
    lead_gain = 0.72 if variant == 3 else 1.05
    for bar in range(bars):
        start = bar * 4 * beat
        chord = chords[bar % 4]
        intro = bar < 4
        # Drums: four-on-the-floor energy with syncopated kicks and ghost snares.
        kick_steps = (0, 2.0, 3.5) if bar % 2 else (0, 2.0, 2.75)
        if variant == 4:
            kick_steps = (0.0, 1.0, 2.0, 3.0)
        elif variant == 1:
            kick_steps = (0.0, 2.0)
        for step in kick_steps:
            at = start + step * beat
            _add_wrap(drums, at, _pan(kick * (0.9 if step == 0 else 0.72), 0.0))
            duck_len = min(int(0.16 * RATE), length)
            idx = (np.arange(duck_len) + int(round(at * RATE)) % length) % length
            pump[idx] = np.minimum(pump[idx], 1.0 - 0.22 * np.exp(-np.arange(duck_len) / RATE / 0.06))
        snare_steps = ((2, 0.74),) if variant == 1 else ((1, 0.66), (3, 0.74))
        for step, gain in snare_steps:
            _add_wrap(drums, start + step * beat, _pan(snare * gain * (0.55 if variant == 3 else 1.0), 0.0))
        if bar % 2:
            _add_wrap(drums, start + 3.75 * beat, _pan(snare * 0.20, -0.15))
        if bar == bars - 1:
            for fill in range(8):
                _add_wrap(drums, start + (3.0 + fill * 0.125) * beat,
                          _pan(snare * (0.10 + 0.05 * fill), (-1) ** fill * 0.2))
        for tick in range(8):
            accent = tick % 4 == 2
            sample = open_hat if accent else hat
            _add_wrap(drums, start + tick * 0.5 * beat,
                      _pan(sample * (0.34 if accent else 0.17) * (1.5 if variant == 3 else 1.0), (-1) ** tick * 0.22))
        # Bass groove follows the station variant pattern.
        root = chord[0] - 12
        for step, sustain, interval in bass_pattern:
            _add_wrap(low, start + step * beat,
                      _pan(bass_line(root + interval, sustain * beat) * 0.50, 0.0))
        # Rhodes comping on 1 and the "and" of 2, plus a soft pad wash.
        comp_gain = 0.62 if intro else 0.85
        for comp_beat, comp_dur in ((0.0, 2.2 * beat), (2.5, 1.45 * beat)):
            for idx, m in enumerate(chord):
                note = _rhodes_note(_midi_hz(m + 12), comp_dur, comp_gain * (0.95 if idx else 0.75))
                _add_wrap(keys, start + comp_beat * beat + idx * 0.012,
                          _pan(note, -0.35 + 0.23 * idx))
        for idx, m in enumerate(chord):
            pad = pad_tone(_midi_hz(m + 12), 4.0 * beat) * (0.05 if intro else 0.075)
            _add_wrap(keys, start + idx * 0.02, _pan(pad, -0.4 + 0.27 * idx))
        # Sparkle arpeggio from the second half (variant 4 drops it, variant 3 starts early).
        if bar >= arp_from_bar and variant != 4:
            tones = [chord[i % 4] + 24 for i in range(8)]
            for tick, m in enumerate(tones):
                _add_wrap(keys, start + tick * 0.5 * beat,
                          _pan(arp_pluck(_midi_hz(m), beat * 0.55) * 0.10, (-1) ** tick * 0.45))
    # Lead melody: one phrase per four bars, lifted in the final phrase.
    # Variant 1 stays mellow an octave down; variant 2 adds a quiet fifth harmony.
    for phrase in range(4):
        phrase_t = phrase * 16.0 * beat
        for m_beat, m_midi, m_dur in melody:
            if phrase == 0 and m_beat < 4.0:
                continue
            lift = (-12 if phrase == 3 and m_beat >= 8.0 else 0) if variant == 1 else (12 if phrase == 3 and m_beat >= 8.0 else 0)
            at = phrase_t + m_beat * beat + rng.uniform(-0.003, 0.003)
            note = _lead_note(_midi_hz(m_midi + lift), m_dur * beat,
                              rng.uniform(0.85, 1.0) * lead_gain, rng)
            _add_wrap(lead, at, _pan(note, -0.12 if phrase % 2 == 0 else 0.12))
            if variant == 2:
                harmony = _lead_note(_midi_hz(m_midi + lift + 7), m_dur * beat,
                                     rng.uniform(0.85, 1.0) * 0.20, rng)
                _add_wrap(lead, at, _pan(harmony, 0.18 if phrase % 2 == 0 else -0.18))
    echo_step = int(round(0.75 * beat * RATE))
    lead_echo = np.column_stack([
        np.roll(lead[:, 1], echo_step) * 0.26 + np.roll(lead[:, 0], echo_step * 2) * 0.10,
        np.roll(lead[:, 0], echo_step) * 0.26 + np.roll(lead[:, 1], echo_step * 2) * 0.10,
    ])
    lead = _plate_reverb_wrap(lead + lead_echo, wet=0.20)
    keys = _plate_reverb_wrap(keys * pump[:, None], wet=0.15)
    low = _plate_reverb_wrap(low, wet=0.05)
    drums = _plate_reverb_wrap(drums, wet=0.07)
    mix = drums * 0.95 + low * 0.95 + keys * 0.95 + lead * 0.90
    mix = np.tanh(mix * 1.35) / np.tanh(1.35)
    rms = float(np.sqrt(np.mean(mix ** 2)))
    if rms > 1e-6:
        mix *= 0.225 / rms
    peak = float(np.max(np.abs(mix)))
    if peak > 0.92:
        mix *= 0.92 / peak
    return np.clip(mix, -0.97, 0.97)


def main() -> None:
    with TemporaryDirectory() as scratch:
        wav = Path(scratch) / "loop.wav"
        for station, name in enumerate(NAMES):
            bpm, chords, melody = TRACKS[name]
            pcm = np.round(render(bpm, chords, melody, station) * 32767).astype("<i2")
            with wave.open(str(wav), "wb") as output:
                output.setparams((2, 2, RATE, 0, "NONE", "not compressed"))
                output.writeframes(pcm.tobytes())
            path = OUT_DIR / f"arcade_{name}.ogg"
            run(["ffmpeg", "-nostdin", "-v", "error", "-y", "-i", str(wav), "-q:a", "5", str(path)], check=True)
            print(f"{path.name}  {bpm} BPM  {pcm.shape[0] / RATE:.2f}s")


if __name__ == "__main__":
    main()
