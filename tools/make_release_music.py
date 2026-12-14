"""Render four seamless looping game BGM tracks using physical modeling & DSP.

No external samples are loaded. Combines waveguide Karplus-Strong plucked
guitar/bass, warm Rhodes electric piano, breathy vibrato lead, humanized
acoustic-hybrid drums, stereo room reverb, and soft bus limiting at 44.1 kHz.
"""
from pathlib import Path
from subprocess import run
from tempfile import TemporaryDirectory
import wave
import numpy as np
from scipy.signal import butter, sosfilt

RATE = 44100
TAU = 2.0 * np.pi
OUT_DIR = Path(__file__).resolve().parents[1] / "audio" / "music"


def _midi_hz(midi: float) -> float:
    return 440.0 * (2.0 ** ((midi - 69.0) / 12.0))


def _sos(x: np.ndarray, btype: str, cutoff, order: int = 2) -> np.ndarray:
    sos = butter(order, cutoff, btype=btype, fs=RATE, output="sos")
    if x.ndim == 2:
        return np.column_stack([sosfilt(sos, x[:, 0]), sosfilt(sos, x[:, 1])])
    return sosfilt(sos, x)


def _pan(mono: np.ndarray, pan: float) -> np.ndarray:
    angle = np.clip((pan + 1.0) * 0.5, 0.0, 1.0) * (np.pi * 0.5)
    return np.column_stack([mono * np.cos(angle), mono * np.sin(angle)])


def _add_wrap(buf: np.ndarray, start_s: float, stereo: np.ndarray) -> None:
    length = buf.shape[0]
    offset = int(round(start_s * RATE)) % length
    n = stereo.shape[0]
    if offset + n <= length:
        buf[offset:offset + n] += stereo
    else:
        first = length - offset
        buf[offset:] += stereo[:first]
        rem = n - first
        if rem <= length:
            buf[:rem] += stereo[first:]
        else:
            # Wrap longer tails cleanly
            idx = (np.arange(n) + offset) % length
            np.add.at(buf, idx, stereo)


def _karplus_strong(freq: float, dur_s: float, brightness: float, damping: float, rng: np.random.Generator) -> np.ndarray:
    """Waveguide plucked string (guitar / electric bass) with pick-position comb."""
    n = int(dur_s * RATE)
    delay = max(2, int(round(RATE / freq)))
    # Fractional delay correction via simple allpass tuning coefficient
    exact_d = RATE / freq
    frac = exact_d - delay

    # Pick excitation: warm filtered noise burst + body thump
    exc = rng.uniform(-1.0, 1.0, delay)
    exc = _sos(exc, "lowpass", min(brightness, RATE * 0.45), order=2)
    # Pick-position comb notch (1/5th along string)
    pick_tap = max(1, delay // 5)
    exc = exc - 0.55 * np.roll(exc, pick_tap)

    out = np.zeros(n, dtype=np.float64)
    ring = exc.copy()
    prev = 0.0
    pos = 0
    # Loop filter coefficient for string decay
    g = damping
    for i in range(n):
        cur = ring[pos]
        # 1-pole lowpass + fractional phase blend
        filtered = (1.0 - frac * 0.35) * (0.52 * cur + 0.48 * prev) + (frac * 0.35) * prev
        prev = cur
        ring[pos] = filtered * g
        out[i] = cur
        pos = (pos + 1) % delay

    # Gentle attack smoothing (2ms) and end release
    t = np.arange(n, dtype=np.float64) / RATE
    env = np.minimum(1.0, t / 0.002) * np.minimum(1.0, (dur_s - t) / 0.035)
    return out * env


def _rhodes_note(freq: float, dur_s: float, vel: float) -> np.ndarray:
    """Warm electric piano: bell tine attack + tube-warm fundamental."""
    n = int(dur_s * RATE)
    t = np.arange(n, dtype=np.float64) / RATE
    attack = np.minimum(1.0, t / 0.005)
    release = np.minimum(1.0, (dur_s - t) / 0.09)
    # Tine metallic bell transient
    tine = np.sin(TAU * (freq * 7.0) * t) * np.exp(-t / 0.028) * 0.16 * vel
    # Warm electric piano body (fundamental + soft 2nd/3rd)
    body = (
        0.78 * np.sin(TAU * freq * t)
        + 0.17 * np.sin(TAU * 2.0 * freq * t) * np.exp(-t / 0.55)
        + 0.05 * np.sin(TAU * 3.0 * freq * t) * np.exp(-t / 0.28)
    ) * np.exp(-t / 1.45)
    sig = np.tanh((body + tine) * (1.2 + 0.4 * vel))
    return sig * attack * release * 0.24 * vel


def _lead_note(freq: float, dur_s: float, vel: float, rng: np.random.Generator) -> np.ndarray:
    """Expressive breathy woodwind/electric-guitar-hybrid lead with delayed vibrato."""
    n = int(dur_s * RATE)
    t = np.arange(n, dtype=np.float64) / RATE
    vib_onset = np.clip((t - 0.09) / 0.12, 0.0, 1.0)
    vib = 1.0 + 0.0042 * vib_onset * np.sin(TAU * 5.3 * t)
    phase = TAU * np.cumsum(freq * vib) / RATE
    # Warm resonant voice (odd + subtle even harmonics, filtered)
    core = (
        0.65 * np.sin(phase)
        + 0.22 * np.sin(2.0 * phase)
        + 0.10 * np.sin(3.0 * phase)
        + 0.04 * np.sin(4.0 * phase)
    )
    core = _sos(core, "lowpass", min(freq * 4.5, 4200.0), order=2)
    # Soft breath chiff at note onset
    breath = _sos(rng.uniform(-1.0, 1.0, n), "bandpass", [max(400.0, freq * 1.1), min(4800.0, freq * 3.8)], order=2)
    breath *= np.exp(-t / 0.032) * 0.14
    env = np.minimum(1.0, t / 0.022) * np.minimum(1.0, (dur_s - t) / 0.06) * np.exp(-t / max(dur_s * 1.4, 0.4))
    return (core * 0.30 + breath) * env * vel


def _drum_kick(vel: float = 1.0) -> np.ndarray:
    dur = 0.28
    n = int(dur * RATE)
    t = np.arange(n, dtype=np.float64) / RATE
    phase = TAU * (47.0 * t + (135.0 - 47.0) * 0.022 * (1.0 - np.exp(-t / 0.022)))
    body = np.tanh(np.sin(phase) * 1.7) * np.exp(-t / 0.095)
    click = np.sin(TAU * 1450.0 * t) * np.exp(-t / 0.003) * 0.18
    return (body * 0.62 + click) * vel * np.minimum(1.0, t / 0.001)


def _drum_snare(vel: float, rng: np.random.Generator) -> np.ndarray:
    dur = 0.24
    n = int(dur * RATE)
    t = np.arange(n, dtype=np.float64) / RATE
    p = TAU * (178.0 * t + 75.0 * 0.014 * (1.0 - np.exp(-t / 0.014)))
    body = (0.65 * np.sin(p) + 0.35 * np.sin(1.62 * p)) * np.exp(-t / 0.055)
    wires = _sos(rng.uniform(-1.0, 1.0, n), "bandpass", [1300.0, 8200.0], order=2) * np.exp(-t / 0.095)
    snap = np.tanh((body * 0.48 + wires * 0.68) * 1.35)
    return snap * vel * 0.56 * np.minimum(1.0, t / 0.001)


def _drum_hat(open_hat: bool, vel: float, rng: np.random.Generator) -> np.ndarray:
    dur = 0.22 if open_hat else 0.065
    n = int(dur * RATE)
    t = np.arange(n, dtype=np.float64) / RATE
    decay = 0.085 if open_hat else 0.018
    # Metallic shimmer + air hiss
    metal = sum(np.sin(TAU * f * t) for f in (3420.0, 4910.0, 6830.0, 8940.0)) * 0.12
    hiss = rng.uniform(-1.0, 1.0, n)
    sig = _sos(metal + hiss, "highpass", 6200.0, order=2) * np.exp(-t / decay)
    return sig * vel * 0.20 * np.minimum(1.0, t / 0.001)


def _plate_reverb_wrap(stereo: np.ndarray, wet: float = 0.18) -> np.ndarray:
    """Wrap-around multi-tap stereo room/plate reverb for zero-seam loops."""
    length = stereo.shape[0]
    taps = [
        (0.023, 0.34, -0.5),
        (0.037, 0.28, 0.55),
        (0.053, 0.22, -0.35),
        (0.079, 0.18, 0.40),
        (0.113, 0.13, -0.60),
        (0.151, 0.09, 0.65),
    ]
    reverb = np.zeros_like(stereo)
    mono = 0.5 * (stereo[:, 0] + stereo[:, 1])
    damped = _sos(mono, "bandpass", [260.0, 4600.0], order=2)
    for delay_s, gain, pan_p in taps:
        shift = int(round(delay_s * RATE))
        rolled = np.roll(damped, shift)
        reverb += _pan(rolled * gain, pan_p)
    return stereo + reverb * wet


TRACKS = {
    "dash": {
        "bpm": 122.0,
        "swing": 0.010,
        # City-Pop Fmaj7 - Em7 - Dm7 - Cmaj7
        "chords": [
            (53, 57, 60, 64),
            (52, 55, 59, 62),
            (50, 53, 57, 60),
            (48, 52, 55, 59),
        ],
        "melody": [
            (0.5, 76, 0.8), (1.5, 79, 0.6), (2.25, 76, 0.7), (3.0, 74, 0.9),
            (4.5, 72, 0.8), (5.5, 74, 0.6), (6.5, 76, 1.1),
            (8.5, 77, 0.7), (9.5, 76, 0.6), (10.25, 74, 0.7), (11.0, 72, 0.9),
            (12.5, 71, 0.7), (13.5, 72, 0.6), (14.5, 74, 1.0),
        ],
    },
    "hosi": {
        "bpm": 118.0,
        "swing": 0.012,
        # Midnight Shibuya Groove: Dmaj7 - C#m7 - Bm7 - E9sus4
        "chords": [
            (50, 54, 57, 61),
            (49, 52, 56, 59),
            (47, 50, 54, 57),
            (52, 57, 59, 62),
        ],
        "melody": [
            (0.5, 78, 0.8), (1.5, 76, 0.7), (2.5, 73, 0.9), (3.5, 74, 0.5),
            (4.5, 76, 0.9), (5.75, 73, 0.6), (6.5, 71, 1.1),
            (8.5, 74, 0.8), (9.5, 73, 0.6), (10.5, 71, 0.8), (11.5, 69, 0.6),
            (12.5, 71, 0.8), (13.5, 74, 0.7), (14.5, 76, 1.0),
        ],
    },
    "ryu": {
        "bpm": 132.0,
        "swing": 0.0,
        # Boss High-Stakes Fusion: Em9 - Cmaj7 - Am9 - B7
        "chords": [
            (52, 55, 59, 66),
            (48, 52, 55, 59),
            (45, 48, 52, 59),
            (47, 51, 54, 57),
        ],
        "melody": [
            (0.0, 76, 0.7), (0.75, 79, 0.6), (1.5, 83, 0.8), (2.5, 81, 0.7), (3.25, 79, 0.6),
            (4.0, 76, 0.8), (5.0, 79, 0.7), (6.0, 78, 1.2),
            (8.0, 79, 0.7), (8.75, 81, 0.6), (9.5, 83, 0.8), (10.5, 84, 0.7), (11.25, 83, 0.6),
            (12.0, 81, 0.8), (13.0, 79, 0.7), (14.0, 78, 1.2),
        ],
    },
    "hit": {
        "bpm": 128.0,
        "swing": 0.005,
        # Endless Street Momentum: Am9 - Fmaj7 - G6 - Em7
        "chords": [
            (45, 48, 52, 59),
            (53, 57, 60, 64),
            (55, 59, 62, 64),
            (52, 55, 59, 62),
        ],
        "melody": [
            (0.5, 76, 0.7), (1.25, 79, 0.6), (2.0, 81, 0.8), (3.0, 79, 0.7),
            (4.5, 76, 0.7), (5.5, 74, 0.7), (6.25, 72, 1.1),
            (8.5, 74, 0.7), (9.25, 76, 0.6), (10.0, 79, 0.8), (11.0, 76, 0.7),
            (12.5, 74, 0.8), (13.5, 72, 0.7), (14.5, 71, 1.0),
        ],
    },
}


def render_track(name: str, spec: dict) -> np.ndarray:
    bpm = spec["bpm"]
    beat = 60.0 / bpm
    bars = 16
    length = int(round(bars * 4 * beat * RATE))
    rng = np.random.default_rng(abs(hash(name)) % 100000)

    drum_bus = np.zeros((length, 2), dtype=np.float64)
    inst_bus = np.zeros((length, 2), dtype=np.float64)
    lead_bus = np.zeros((length, 2), dtype=np.float64)
    kick_env = np.ones(length, dtype=np.float64)

    chords = spec["chords"]
    melody = spec["melody"]
    swing = spec["swing"]

    kick_sample = _drum_kick(1.0)
    snare_sample = _drum_snare(1.0, rng)
    hat_c = _drum_hat(False, 1.0, rng)
    hat_o = _drum_hat(True, 1.0, rng)

    for bar in range(bars):
        bar_t = bar * 4.0 * beat
        chord = chords[bar % len(chords)]

        # 1. Rhodes lush electric piano comping (syncopated beat 1 & 2.5)
        for comp_beat, comp_dur, vel in ((0.0, 2.2 * beat, 0.85), (2.5, 1.45 * beat, 0.72)):
            t_start = bar_t + comp_beat * beat
            for idx, m in enumerate(chord):
                note_s = _rhodes_note(_midi_hz(m + 12), comp_dur, vel * (0.95 if idx > 0 else 0.75))
                pan_p = -0.35 + 0.23 * idx
                _add_wrap(inst_bus, t_start + idx * 0.012, _pan(note_s, pan_p))

        # 2. Funky Karplus-Strong guitar rhythm chops (beats 1.5, 2.75, 3.5)
        for g_beat, g_vel in ((1.5, 0.52), (2.75, 0.44), (3.5, 0.56)):
            t_g = bar_t + g_beat * beat + rng.uniform(-0.003, 0.003)
            for idx, m in enumerate(chord[1:]):
                pluck = _karplus_strong(_midi_hz(m + 12), 0.28, 4400.0, 0.992, rng)
                _add_wrap(inst_bus, t_g + idx * 0.009, _pan(pluck * 0.22 * g_vel, 0.35 if bar % 2 == 0 else -0.35))

        # 3. Waveguide Electric Bass groove
        root = chord[0] - 12
        fifth = root + 7
        octave = root + 12
        bass_pattern = [
            (0.0, root, 0.75 * beat, 0.95),
            (1.5, root, 0.50 * beat, 0.80),
            (2.0, fifth, 0.45 * beat, 0.82),
            (2.5, octave if bar % 2 == 1 else root, 0.55 * beat, 0.88),
            (3.25, fifth, 0.45 * beat, 0.78),
        ]
        for b_beat, b_midi, b_dur, b_vel in bass_pattern:
            b_sig = _karplus_strong(_midi_hz(b_midi), b_dur, 1800.0, 0.9965, rng)
            _add_wrap(inst_bus, bar_t + b_beat * beat, _pan(b_sig * 0.58 * b_vel, 0.0))

        # 4. Humanized Drums (Kick, Snare + Ghost notes, Swung Hi-hats)
        for k_beat, k_vel in ((0.0, 1.0), (2.0, 0.92)) + (((3.5, 0.65),) if bar % 2 == 1 else ()):
            kt = bar_t + k_beat * beat + rng.uniform(-0.002, 0.002)
            _add_wrap(drum_bus, kt, _pan(kick_sample * k_vel, 0.0))
            # Subtle pump ducking envelope
            k_idx = int(round(kt * RATE)) % length
            duck_len = min(int(0.18 * RATE), length)
            dt_arr = np.arange(duck_len) / RATE
            duck_curve = 1.0 - 0.24 * np.exp(-dt_arr / 0.065)
            idx_arr = (np.arange(duck_len) + k_idx) % length
            kick_env[idx_arr] = np.minimum(kick_env[idx_arr], duck_curve)

        for s_beat, s_vel in ((1.0, 0.95), (3.0, 0.98), (1.75, 0.22), (3.75, 0.26)):
            st = bar_t + s_beat * beat + rng.uniform(-0.004, 0.004)
            _add_wrap(drum_bus, st, _pan(snare_sample * s_vel, 0.05 if s_vel > 0.5 else -0.15))

        for step in range(8):
            h_beat = step * 0.5
            h_swing = swing if (step % 2 == 1) else 0.0
            is_open = (step == 7 and bar % 2 == 1)
            h_vel = 0.85 if step % 2 == 0 else 0.58
            h_vel *= rng.uniform(0.88, 1.08)
            ht = bar_t + h_beat * beat + h_swing + rng.uniform(-0.003, 0.003)
            _add_wrap(drum_bus, ht, _pan((hat_o if is_open else hat_c) * h_vel, 0.28))

    # 5. Expressive Melody Lead over 4-bar phrases (repeats every 4 bars = 4 phrases)
    for phrase in range(bars // 4):
        phrase_t = phrase * 16.0 * beat
        for m_beat, m_midi, m_dur_beats in melody:
            # Subtle octave lift on phrase 2 & 3 for musical progression
            lift = 12 if (phrase == 2 and m_beat >= 8.0) else 0
            t_m = phrase_t + m_beat * beat + rng.uniform(-0.004, 0.004)
            note = _lead_note(_midi_hz(m_midi + lift), m_dur_beats * beat, rng.uniform(0.85, 1.0), rng)
            _add_wrap(lead_bus, t_m, _pan(note, -0.12 if phrase % 2 == 0 else 0.12))

    # Dotted-eighth stereo ping-pong delay on lead
    d_step = int(round(0.75 * beat * RATE))
    lead_echo = np.column_stack([
        np.roll(lead_bus[:, 1], d_step) * 0.28 + np.roll(lead_bus[:, 0], d_step * 2) * 0.12,
        np.roll(lead_bus[:, 0], d_step) * 0.28 + np.roll(lead_bus[:, 1], d_step * 2) * 0.12,
    ])
    lead_bus = _plate_reverb_wrap(lead_bus + lead_echo, wet=0.22)
    inst_bus = _plate_reverb_wrap(inst_bus * kick_env[:, None], wet=0.16)
    drum_bus = _plate_reverb_wrap(drum_bus, wet=0.08)

    mix = drum_bus * 0.92 + inst_bus * 0.88 + lead_bus * 0.85
    # Warm analog-style bus saturation & peak safety
    mix = np.tanh(mix * 1.25) / np.tanh(1.25)
    peak = float(np.max(np.abs(mix)))
    if peak > 1e-6:
        mix *= 0.89 / peak
    return np.clip(mix, -0.98, 0.98)


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory() as scratch:
        wav_path = Path(scratch) / "bgm.wav"
        for name, spec in TRACKS.items():
            stereo = render_track(name, spec)
            pcm = np.round(stereo * 32767.0).astype("<i2")
            with wave.open(str(wav_path), "wb") as wf:
                wf.setparams((2, 2, RATE, 0, "NONE", "not compressed"))
                wf.writeframes(pcm.tobytes())
            out_ogg = OUT_DIR / f"kana_{name}.ogg"
            run(
                [
                    "ffmpeg", "-nostdin", "-hide_banner", "-loglevel", "error", "-y",
                    "-i", str(wav_path), "-c:a", "libvorbis", "-q:a", "5", str(out_ogg),
                ],
                check=True,
            )
            print(f"Rendered {out_ogg.name} ({stereo.shape[0] / RATE:.2f}s)")


if __name__ == "__main__":
    main()
