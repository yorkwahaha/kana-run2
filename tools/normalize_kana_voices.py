"""Peak-normalize every kana voice sample to a consistent level.

The original samples spanned ~11 dB of peak level (e.g. shi/chi far quieter
than a/ra), so prompts could be missed on quiet consonant-initial kana.
Each file is gained so its peak lands at TARGET_DB (gain capped), then
re-encoded as mono 24 kHz MP3, matching the source format.
"""
import subprocess
import sys
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
VOICE_DIR = ROOT / "audio" / "kana"
TARGET_PEAK = 10 ** (-3.0 / 20.0)
MAX_GAIN_DB = 14.0


def measure_peak(path: Path) -> float:
    raw = subprocess.run(
        ["ffmpeg", "-nostdin", "-v", "error", "-i", str(path),
         "-f", "f32le", "-ac", "1", "-ar", "24000", "-"],
        capture_output=True, check=True).stdout
    samples = np.frombuffer(raw, dtype=np.float32)
    peak = float(np.max(np.abs(samples))) if samples.size else 0.0
    return max(peak, 1e-6)


def main() -> int:
    files = sorted(VOICE_DIR.glob("*.mp3"))
    if not files:
        print("no voice files found", file=sys.stderr)
        return 1
    for path in files:
        peak = measure_peak(path)
        gain_db = min(20.0 * np.log10(TARGET_PEAK / peak), MAX_GAIN_DB)
        gain_db = max(gain_db, -12.0)
        tmp = path.with_suffix(".norm.mp3")
        subprocess.run(
            ["ffmpeg", "-nostdin", "-v", "error", "-y", "-i", str(path),
             "-af", f"volume={gain_db:.2f}dB", "-ac", "1", "-ar", "24000",
             "-codec:a", "libmp3lame", "-b:a", "64k", str(tmp)],
            check=True)
        tmp.replace(path)
        print(f"{path.name:12s} peak {peak:.3f} gain {gain_db:+.1f} dB")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
