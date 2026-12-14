"""Render a seamless filtered-noise wind loop for sprint/rush layers."""
from subprocess import run
from tempfile import TemporaryDirectory
from pathlib import Path
import wave

import numpy as np

RATE = 44100
OUT = Path(__file__).resolve().parents[1] / "audio" / "sfx_release" / "wind.ogg"


def loop_noise(seconds: float, seed: int) -> np.ndarray:
    # Periodic spectrum => the loop joins seamlessly by construction.
    n = round(RATE * seconds)
    rng = np.random.default_rng(seed)
    freqs = np.fft.rfftfreq(n, 1.0 / RATE)
    rolloff = 1.0 / (1.0 + (freqs / 420.0) ** 2)
    spectrum = (rng.normal(size=freqs.size) + 1j * rng.normal(size=freqs.size)) * rolloff
    spectrum[0] = 0.0
    signal = np.fft.irfft(spectrum, n)
    return signal / np.max(np.abs(signal))


def main() -> None:
    mix = np.column_stack([loop_noise(4.0, 41), loop_noise(4.0, 97)])
    # Slow breathing swell that also wraps cleanly (integer cycles per loop).
    t = np.arange(mix.shape[0]) / RATE
    swell = 0.78 + 0.22 * np.sin(2 * np.pi * t / 4.0)
    mix *= swell[:, None]
    mix = np.tanh(mix * 1.4)
    mix *= 0.55 / np.max(np.abs(mix))
    pcm = np.round(mix * 32767).astype("<i2")
    with TemporaryDirectory() as scratch:
        wav = Path(scratch) / "wind.wav"
        with wave.open(str(wav), "wb") as output:
            output.setparams((2, 2, RATE, 0, "NONE", "not compressed"))
            output.writeframes(pcm.tobytes())
        run(["ffmpeg", "-nostdin", "-v", "error", "-y", "-i", str(wav), "-q:a", "5", str(OUT)], check=True)
    print(f"{OUT.name} {pcm.shape[0] / RATE:.2f}s seamless")


if __name__ == "__main__":
    main()
