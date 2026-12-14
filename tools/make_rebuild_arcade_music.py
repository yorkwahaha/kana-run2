"""Render the ten original breakbeat loops for the rebuild's quick routes."""
from subprocess import run
from tempfile import TemporaryDirectory
from pathlib import Path
import wave

import numpy as np

from make_release_music import (
    OUT_DIR, RATE, TAU, _add_wrap, _drum_hat, _drum_kick, _drum_snare, _midi_hz, _pan, _sos,
)


# Bass roots and an eight-beat hook for each station.
TRACKS = {
    "platform": (160, [33, 29, 36, 31], [69, 72, 76, 74, 72, 67, 69, 76]),
    "viaduct": (166, [38, 34, 29, 36], [74, 77, 81, 79, 84, 81, 77, 72]),
    "market": (170, [40, 36, 33, 35], [76, 79, 83, 88, 84, 83, 79, 78]),
    "harbor": (174, [30, 38, 33, 37], [78, 81, 85, 88, 90, 85, 81, 80]),
    "slope": (178, [34, 41, 29, 38], [76, 79, 83, 81, 84, 81, 79, 76]),
    "atelier": (176, [36, 31, 39, 34], [81, 84, 88, 86, 83, 88, 90, 86]),
    "bamboo": (180, [37, 33, 40, 35], [83, 86, 90, 88, 86, 90, 91, 88]),
    "terrace": (182, [39, 34, 37, 32], [85, 88, 91, 89, 92, 89, 86, 88]),
    "fog": (180, [35, 42, 38, 33], [84, 88, 92, 90, 93, 90, 88, 85]),
    "terminus": (186, [41, 36, 44, 39], [88, 92, 95, 93, 96, 93, 90, 88]),
}


def bass(note: int, duration: float) -> np.ndarray:
    t = np.arange(round(RATE * duration)) / RATE
    phase = TAU * _midi_hz(note) * t
    reese = np.sin(phase * 1.006) - np.sin(phase * 0.994)
    body = np.tanh(1.5 * (0.78 * np.sin(phase) + 0.25 * reese + 0.32 * np.sin(2 * phase)))
    envelope = np.minimum(t / 0.006, 1.0) * np.minimum((duration - t) / 0.035, 1.0)
    return body * envelope * np.exp(-t * 1.9)


def stab(note: int, duration: float, detune: float) -> np.ndarray:
    t = np.arange(round(RATE * duration)) / RATE
    phase = TAU * _midi_hz(note) * t * detune
    tone = np.sin(phase) + 0.32 * np.sin(2.0 * phase) + 0.20 * np.sin(3.0 * phase) + 0.07 * np.sin(5.0 * phase)
    envelope = np.minimum(t / 0.009, 1.0) * np.exp(-t * 6.0) * np.minimum((duration - t) / 0.04, 1.0)
    return tone * envelope


def render(bpm: int, roots: list[int], hook: list[int], station: int) -> np.ndarray:
    beat = 60.0 / bpm
    rng = np.random.default_rng(9330 + station)
    shape = (round(64 * beat * RATE), 2)
    drums, low, synth = (np.zeros(shape) for _ in range(3))
    kick = _drum_kick(1.0)
    snare = _drum_snare(1.0, rng)
    hat = _drum_hat(False, 1.0, rng)
    open_hat = _drum_hat(True, 1.0, rng)
    for bar in range(16):
        start = bar * 4 * beat
        root = roots[bar % 4]
        kick_steps = (0, 1.5, 2.5) if (bar + station) % 2 == 0 else (0, 2.25, 3.5)
        for step in kick_steps:
            _add_wrap(drums, start + step * beat, _pan(kick * (0.81 if step == 0 else 0.65), 0.0))
        for step, gain in ((1, 0.62), (3, 0.70), (3.75, 0.20 if bar % 2 else 0.09)):
            _add_wrap(drums, start + step * beat, _pan(snare * gain, 0.0))
        for tick in range(8):
            accent = (tick % 4 == 2)
            sample = open_hat if accent else hat
            _add_wrap(drums, start + (tick * 0.5) * beat, _pan(sample * (0.37 if accent else 0.18), (-1) ** tick * 0.22))
        for step, sustain, interval in ((0.0, 0.82, 0), (1.0, 0.42, 12), (1.75, 0.65, 0), (2.5, 0.86, 0), (3.5, 0.44, 7)):
            _add_wrap(low, start + step * beat, _pan(bass(root + interval, sustain * beat) * 0.43, 0.0))
        for i, step in enumerate((0.0, 0.75, 1.5, 2.5) if bar % 2 == 0 else (0.25, 1.0, 2.0, 3.25)):
            note = hook[(bar % 2) * 4 + i]
            gain = 0.16 if 8 <= bar < 12 else 0.12
            s = stab(note, beat * 0.92, 1.0)
            harmony = stab(note - (5 if i % 2 else 12), beat * 0.8, 1.003)
            _add_wrap(synth, start + step * beat, _pan(s * gain, 0.25))
            _add_wrap(synth, start + (step + 0.025) * beat, _pan(harmony * gain * 0.75, -0.34))
    echo = np.roll(synth[:, ::-1], round(beat * 0.75 * RATE), axis=0)
    mix = drums + low + synth + echo * 0.23
    mix = np.tanh(_sos(mix, "highpass", 34) * 1.8)
    return mix * (0.84 / np.max(np.abs(mix)))


def main() -> None:
    with TemporaryDirectory() as scratch:
        wav = Path(scratch) / "loop.wav"
        for station, (name, (bpm, roots, hook)) in enumerate(TRACKS.items()):
            pcm = np.round(render(bpm, roots, hook, station) * 32767).astype("<i2")
            with wave.open(str(wav), "wb") as output:
                output.setparams((2, 2, RATE, 0, "NONE", "not compressed"))
                output.writeframes(pcm.tobytes())
            path = OUT_DIR / f"arcade_{name}.ogg"
            run(["ffmpeg", "-nostdin", "-v", "error", "-y", "-i", str(wav), "-q:a", "5", str(path)], check=True)
            print(f"{path.name}  {bpm} BPM  {pcm.shape[0] / RATE:.2f}s")


if __name__ == "__main__":
    main()
