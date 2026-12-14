"""Render coin, footstep, and fever cues for the rebuild's deluxe pass."""
from pathlib import Path
from subprocess import run
from tempfile import TemporaryDirectory
import wave

import numpy as np
from scipy.signal import butter, sosfilt

RATE = 44100
TAU = 2.0 * np.pi
DEST = Path(__file__).resolve().parents[1] / "audio" / "sfx_release"


def _sos(x, btype, cutoff, order=2):
    sos = butter(order, cutoff, btype=btype, fs=RATE, output="sos")
    return sosfilt(sos, x)


def _pan(mono, pan):
    angle = np.clip((pan + 1.0) * 0.5, 0.0, 1.0) * (np.pi * 0.5)
    return np.column_stack([mono * np.cos(angle), mono * np.sin(angle)])


def _master(stereo, ceiling=0.85):
    driven = np.tanh(stereo * 1.3) / np.tanh(1.3)
    peak = float(np.max(np.abs(driven)))
    if peak > ceiling:
        driven *= ceiling / peak
    return np.clip(driven, -0.98, 0.98)


def _render(name, stereo):
    DEST.mkdir(parents=True, exist_ok=True)
    pcm = np.round(stereo * 32767).astype("<i2")
    with TemporaryDirectory() as scratch:
        wav = Path(scratch) / "clip.wav"
        with wave.open(str(wav), "wb") as out:
            out.setparams((2, 2, RATE, 0, "NONE", "not compressed"))
            out.writeframes(pcm.tobytes())
        run(["ffmpeg", "-nostdin", "-v", "error", "-y", "-i", str(wav),
             "-q:a", "6", str(DEST / f"{name}.ogg")], check=True)
    print(f"{name}.ogg")


def build_coin():
    dur = 0.28
    n = int(dur * RATE)
    t = np.arange(n) / RATE
    rng = np.random.default_rng(7)
    sig = np.zeros(n)
    for freq, start, amp, decay in ((987.77, 0.0, 0.55, 0.055), (1318.51, 0.065, 0.62, 0.13)):
        local = np.maximum(t - start, 0.0)
        mask = (t >= start).astype(float)
        tone = (np.sin(TAU * freq * local) + 0.35 * np.sin(TAU * freq * 2.76 * local)
                + 0.12 * np.sin(TAU * freq * 5.4 * local))
        sig += tone * np.exp(-local / decay) * amp * mask
    sparkle = _sos(rng.uniform(-1, 1, n) * np.exp(-t / 0.02), "highpass", 5200.0) * 0.12
    sig += sparkle
    return _master(_pan(sig, 0.12), 0.80)


def build_step():
    dur = 0.11
    n = int(dur * RATE)
    t = np.arange(n) / RATE
    rng = np.random.default_rng(11)
    scrape = _sos(rng.uniform(-1, 1, n) * np.exp(-t / 0.030), "lowpass", 900.0) * 0.55
    thump_phase = TAU * (72.0 * t + 38.0 * 0.02 * (1.0 - np.exp(-t / 0.02)))
    thump = np.sin(thump_phase) * np.exp(-t / 0.035) * 0.5
    snap = _sos(rng.uniform(-1, 1, n) * np.exp(-t / 0.006), "bandpass", [900.0, 2600.0]) * 0.22
    return _master(_pan(scrape + thump + snap, 0.0), 0.62)


def build_fever():
    dur = 0.75
    n = int(dur * RATE)
    t = np.arange(n) / RATE
    rng = np.random.default_rng(23)
    sweep = 196.0 + (880.0 - 196.0) * (t / 0.30) ** 2
    sweep = np.where(t < 0.30, sweep, 880.0)
    phase = TAU * np.cumsum(sweep) / RATE
    riser_env = np.minimum(t / 0.28, 1.0) * np.where(t < 0.30, 1.0, np.exp(-(t - 0.30) / 0.10))
    riser = (0.30 * np.sin(phase) + 0.16 * np.sin(2 * phase) + 0.08 * np.sin(3 * phase)) * riser_env
    noise = _sos(rng.uniform(-1, 1, n), "bandpass", [1200.0, 5200.0]) * riser_env * 0.16
    chord = np.zeros(n)
    for freq, pan_delay in ((523.25, 0.28), (659.25, 0.30), (783.99, 0.32), (1046.5, 0.34)):
        local = np.maximum(t - pan_delay, 0.0)
        mask = (t >= pan_delay).astype(float)
        chord += (np.sin(TAU * freq * local) + 0.3 * np.sin(TAU * freq * 2.0 * local)) * np.exp(-local / 0.16) * 0.20 * mask
    sub_phase = TAU * (55.0 * t + 90.0 * 0.03 * (1.0 - np.exp(-t / 0.03)))
    sub = np.sin(sub_phase) * np.where(t >= 0.28, np.exp(-(t - 0.28) / 0.12), 0.15) * 0.35
    return _master(_pan(riser + noise + chord + sub, 0.0), 0.88)


if __name__ == "__main__":
    _render("coin", build_coin())
    _render("step", build_step())
    _render("fever", build_fever())
    print("Rendered 3 deluxe SFX")
