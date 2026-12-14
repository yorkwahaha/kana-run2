"""Render punchy, multi-layered arcade sound effects with numpy, scipy, and ffmpeg.

No external samples are loaded. Every cue combines physical transient modeling,
band-shaped debris textures, modal harmonic resonators, early street reflections,
and soft-knee mastering so impacts feel crisp and tactile on both mobile speakers
and headphones.
"""
from pathlib import Path
from subprocess import run
import numpy as np
from scipy.signal import butter, sosfilt

RATE = 44100
TAU = 2.0 * np.pi
DEST = Path(__file__).resolve().parents[1] / "audio" / "sfx_release"


def _sos_filter(x: np.ndarray, btype: str, cutoff, order: int = 2) -> np.ndarray:
    sos = butter(order, cutoff, btype=btype, fs=RATE, output="sos")
    if x.ndim == 2:
        return np.column_stack([sosfilt(sos, x[:, 0]), sosfilt(sos, x[:, 1])])
    return sosfilt(sos, x)


def _pan(mono: np.ndarray, pan: float) -> np.ndarray:
    """Equal-power pan (-1 = left, 0 = center, +1 = right)."""
    p = np.clip((pan + 1.0) * 0.5, 0.0, 1.0)
    angle = p * (np.pi * 0.5)
    return np.column_stack([mono * np.cos(angle), mono * np.sin(angle)])


def _room_reflect(stereo: np.ndarray, wet: float = 0.18) -> np.ndarray:
    """Short damped early reflections to place impacts in an open street space."""
    if wet <= 0.0:
        return stereo
    taps = [
        (0.011, 0.48, -0.55),
        (0.019, 0.36, 0.60),
        (0.031, 0.24, -0.35),
        (0.047, 0.16, 0.45),
    ]
    out = stereo.copy()
    n = stereo.shape[0]
    for delay_s, gain, tap_pan in taps:
        d = int(delay_s * RATE)
        if d >= n:
            continue
        mono_src = 0.5 * (stereo[:-d, 0] + stereo[:-d, 1])
        damped = _sos_filter(mono_src, "lowpass", 3400.0, order=2)
        ref = _pan(damped * gain * wet, tap_pan)
        out[d:] += ref
    return out


def _soft_master(stereo: np.ndarray, drive: float = 1.35, ceiling: float = 0.91) -> np.ndarray:
    driven = np.tanh(stereo * drive) / np.tanh(drive)
    peak = float(np.max(np.abs(driven)))
    if peak > 1e-6:
        driven *= min(ceiling / peak, 1.0) if peak > ceiling else (ceiling / max(peak, ceiling * 0.65))
    return np.clip(driven, -0.98, 0.98)


def _fade(stereo: np.ndarray, attack_s: float = 0.0015, release_s: float = 0.025) -> np.ndarray:
    n = stereo.shape[0]
    t = np.arange(n, dtype=np.float64) / RATE
    env = np.minimum(1.0, np.minimum(t / max(attack_s, 1e-5), (n / RATE - t) / max(release_s, 1e-5)))
    env = np.clip(env, 0.0, 1.0)
    return stereo * env[:, None]


def render_ogg(name: str, stereo: np.ndarray, quality: str = "6") -> None:
    stereo = _fade(stereo)
    pcm = np.round(np.clip(stereo, -1.0, 1.0) * 32767.0).astype("<i2")
    run(
        [
            "ffmpeg", "-nostdin", "-hide_banner", "-loglevel", "error", "-y",
            "-f", "s16le", "-ar", str(RATE), "-ac", "2", "-i", "pipe:0",
            "-c:a", "libvorbis", "-q:a", quality, str(DEST / f"{name}.ogg"),
        ],
        input=pcm.tobytes(),
        check=True,
    )


def _pitch_sweep(t: np.ndarray, f_start: float, f_end: float, tau_s: float) -> np.ndarray:
    """Instantaneous phase of f(t) = f_end + (f_start - f_end) * exp(-t / tau_s)."""
    phase = TAU * (f_end * t + (f_start - f_end) * tau_s * (1.0 - np.exp(-t / tau_s)))
    return phase


def _modal_chime(t: np.ndarray, freq: float, decay_s: float, partials: list[tuple[float, float, float]]) -> np.ndarray:
    """Rich marimba/crystal modal partials: (ratio, amp, decay_scale)."""
    sig = np.zeros_like(t)
    for ratio, amp, d_scale in partials:
        f = freq * ratio
        if f >= RATE * 0.45:
            continue
        sig += amp * np.sin(TAU * f * t) * np.exp(-t / (decay_s * d_scale))
    return sig


def build_shatter(ratio: float, seed: int) -> np.ndarray:
    dur = 1.147
    n = int(round(dur * RATE))
    t = np.arange(n, dtype=np.float64) / RATE
    rng = np.random.default_rng(seed)

    # 1. Chest-punch sub/low-mid thump (Audible even on phone speakers)
    pitch_w = np.clip(ratio ** -0.15, 0.85, 1.15)
    sub_phase = _pitch_sweep(t, 185.0 * pitch_w, 46.0, 0.032)
    sub = (0.78 * np.sin(sub_phase) + 0.25 * np.sin(2.0 * sub_phase)) * np.exp(-t / 0.085)
    knock = np.sin(TAU * (125.0 * pitch_w) * t) * np.exp(-t / 0.035) * 0.42
    low_layer = _pan(np.tanh((sub + knock) * 1.8), 0.0)

    # 2. Triple-snap crisp stone fracture transient (0..32 ms)
    raw_crack = rng.uniform(-1.0, 1.0, n)
    crack_env = (
        1.00 * np.exp(-t / 0.0055)
        + 0.65 * np.where(t >= 0.007, np.exp(-(t - 0.007) / 0.006), 0.0)
        + 0.42 * np.where(t >= 0.017, np.exp(-(t - 0.017) / 0.008), 0.0)
    )
    crack_band = _sos_filter(raw_crack * crack_env, "bandpass", [1500.0, 6800.0], order=2)
    crack_layer = _pan(crack_band * 1.45, 0.0)

    # 3. Stereo scattering gravel & crystal shards (10..420 ms)
    debris = np.zeros((n, 2), dtype=np.float64)
    for _ in range(14):
        start_t = rng.uniform(0.008, 0.16)
        idx = int(start_t * RATE)
        g_len = int(rng.uniform(0.025, 0.095) * RATE)
        if idx + g_len >= n:
            continue
        gt = np.arange(g_len, dtype=np.float64) / RATE
        grain = rng.uniform(-1.0, 1.0, g_len) * np.exp(-gt / rng.uniform(0.010, 0.028))
        lo = rng.uniform(1100.0, 3400.0)
        hi = min(lo * rng.uniform(1.4, 2.2), 9500.0)
        grain = _sos_filter(grain, "bandpass", [lo, hi], order=2)
        pan_pos = rng.uniform(-0.85, 0.85)
        amp = rng.uniform(0.16, 0.34)
        debris[idx:idx + g_len] += _pan(grain * amp, pan_pos)

    # 4. Musical pentatonic crystal-marimba resonance (stereo detuned)
    base_f = 523.25 * ratio
    partials = [(1.0, 0.55, 1.0), (2.0, 0.30, 0.68), (2.996, 0.18, 0.42), (4.03, 0.10, 0.24)]
    tone_l = _modal_chime(t, base_f * 0.9985, 0.19, partials)
    tone_r = _modal_chime(t, base_f * 1.0015, 0.19, partials)
    # Soft pick attack on the chime
    tone_env = 1.0 - np.exp(-t / 0.0025)
    chime = np.column_stack([tone_l * tone_env, tone_r * tone_env]) * 0.48

    mix = low_layer * 0.72 + crack_layer * 0.65 + debris * 0.85 + chime
    mix = _room_reflect(mix, wet=0.20)
    return _soft_master(mix, drive=1.45, ceiling=0.92)


def build_shatter_shield() -> np.ndarray:
    dur = 1.147
    n = int(round(dur * RATE))
    t = np.arange(n, dtype=np.float64) / RATE
    rng = np.random.default_rng(108)

    # Massive sub drop + punch
    sub_phase = _pitch_sweep(t, 240.0, 34.0, 0.055)
    sub = np.tanh((0.90 * np.sin(sub_phase) + 0.35 * np.sin(2.0 * sub_phase)) * 1.9) * np.exp(-t / 0.14)

    # Energy barrier glass/plasma shatter sweep
    noise = rng.uniform(-1.0, 1.0, n)
    hi_shatter = _sos_filter(noise * np.exp(-t / 0.18), "bandpass", [2200.0, 9500.0], order=2)
    mid_crunch = _sos_filter(noise * np.exp(-t / 0.09), "bandpass", [650.0, 2100.0], order=2)

    # Wide heroic power-chord shimmer (G4 + D5 + G5 + B5)
    chord = np.zeros((n, 2), dtype=np.float64)
    for freq, pan_p, delay_s in [(392.0, -0.35, 0.0), (587.33, 0.35, 0.015), (783.99, -0.55, 0.03), (987.77, 0.55, 0.045)]:
        t_shift = np.maximum(0.0, t - delay_s)
        mask = (t >= delay_s).astype(np.float64)
        voice = _modal_chime(t_shift, freq, 0.28, [(1.0, 0.5, 1.0), (2.0, 0.28, 0.65), (3.0, 0.12, 0.35)]) * mask
        chord += _pan(voice * 0.38, pan_p)

    mix = _pan(sub * 0.85 + mid_crunch * 0.65, 0.0) + np.column_stack([hi_shatter, np.roll(hi_shatter, 90)]) * 0.52 + chord
    mix = _room_reflect(mix, wet=0.26)
    return _soft_master(mix, drive=1.55, ceiling=0.93)


def build_miss() -> np.ndarray:
    """Heavy blunt collision thud + dissonant rock crunch."""
    dur = 0.45
    n = int(dur * RATE)
    t = np.arange(n, dtype=np.float64) / RATE
    rng = np.random.default_rng(77)

    # Blunt body thud
    thud_p = _pitch_sweep(t, 145.0, 44.0, 0.035)
    thud = np.tanh(np.sin(thud_p) * 2.1) * np.exp(-t / 0.09) * 0.72

    # Two-step descending dissonant low-buzz (not a raw sine droop)
    f_buzz = np.where(t < 0.11, 196.0 - 180.0 * t, 146.8 - 95.0 * (t - 0.11))
    phase1 = TAU * np.cumsum(f_buzz) / RATE
    phase2 = TAU * np.cumsum(f_buzz * 1.06) / RATE  # minor-second grit
    raw_buzz = 0.5 * (np.tanh(2.2 * np.sin(phase1)) + np.tanh(2.2 * np.sin(phase2)))
    buzz = _sos_filter(raw_buzz, "lowpass", 1350.0, order=2) * np.exp(-t / 0.14) * 0.55

    # Low rock scrape
    scrape = _sos_filter(rng.uniform(-1.0, 1.0, n) * np.exp(-t / 0.065), "bandpass", [320.0, 1400.0], order=2) * 0.65

    mix = _pan(thud + buzz + scrape, 0.0)
    mix = _room_reflect(mix, wet=0.14)
    return _soft_master(mix, drive=1.4, ceiling=0.88)


def build_shift() -> np.ndarray:
    """Snappy aerodynamic lane-switch whoosh + subtle footstep snap."""
    dur = 0.14
    n = int(dur * RATE)
    t = np.arange(n, dtype=np.float64) / RATE
    rng = np.random.default_rng(19)

    env = np.sin(np.pi * np.clip(t / dur, 0.0, 1.0)) ** 1.1
    noise = rng.uniform(-1.0, 1.0, n) * env
    whoosh_lo = _sos_filter(noise, "bandpass", [500.0, 1800.0], order=2)
    whoosh_hi = _sos_filter(noise, "bandpass", [1800.0, 4600.0], order=2)
    snap = np.sin(_pitch_sweep(t, 260.0, 95.0, 0.015)) * np.exp(-t / 0.018) * 0.35

    l = snap + whoosh_lo * 0.65 + np.roll(whoosh_hi, 35) * 0.35
    r = snap + whoosh_lo * 0.65 + whoosh_hi * 0.35
    return _soft_master(np.column_stack([l, r]), drive=1.2, ceiling=0.72)


def build_tick() -> np.ndarray:
    """Crisp soft wooden/air miss tick."""
    dur = 0.10
    n = int(dur * RATE)
    t = np.arange(n, dtype=np.float64) / RATE
    p = _pitch_sweep(t, 760.0, 380.0, 0.018)
    sig = _modal_chime(t, 520.0, 0.025, [(1.0, 0.6, 1.0), (2.1, 0.25, 0.5)]) + 0.35 * np.sin(p) * np.exp(-t / 0.022)
    return _soft_master(_pan(sig * 0.65, 0.0), drive=1.1, ceiling=0.62)


def build_ui_click(freq_a: float, freq_b: float, dur: float, decay: float, amp: float) -> np.ndarray:
    n = int(dur * RATE)
    t = np.arange(n, dtype=np.float64) / RATE
    p = _pitch_sweep(t, freq_a, freq_b, min(0.018, decay))
    tone = 0.65 * np.sin(p) + 0.25 * np.sin(2.0 * p) * np.exp(-t / (decay * 0.6))
    tone *= np.exp(-t / decay)
    return _soft_master(_pan(tone * amp, 0.0), drive=1.1, ceiling=amp)


def build_star() -> np.ndarray:
    dur = 0.62
    n = int(dur * RATE)
    t = np.arange(n, dtype=np.float64) / RATE
    notes = [(659.25, 0.0, -0.25), (830.61, 0.055, 0.25), (987.77, 0.11, -0.15), (1318.51, 0.165, 0.15)]
    mix = np.zeros((n, 2), dtype=np.float64)
    for freq, offset, pan_p in notes:
        ts = np.maximum(0.0, t - offset)
        mask = (t >= offset).astype(np.float64)
        chime = _modal_chime(ts, freq, 0.16, [(1.0, 0.6, 1.0), (2.0, 0.3, 0.7), (3.0, 0.14, 0.4)]) * mask
        mix += _pan(chime * 0.42, pan_p)
    mix = _room_reflect(mix, wet=0.25)
    return _soft_master(mix, drive=1.2, ceiling=0.82)


def build_heal() -> np.ndarray:
    dur = 0.56
    n = int(dur * RATE)
    t = np.arange(n, dtype=np.float64) / RATE
    notes = [(349.23, 0.0, -0.3), (440.0, 0.05, 0.3), (523.25, 0.10, -0.2), (698.46, 0.15, 0.2)]
    mix = np.zeros((n, 2), dtype=np.float64)
    for freq, offset, pan_p in notes:
        ts = np.maximum(0.0, t - offset)
        mask = (t >= offset).astype(np.float64)
        sw = (1.0 - np.exp(-ts / 0.025)) * mask
        voice = _modal_chime(ts, freq, 0.20, [(1.0, 0.65, 1.0), (2.0, 0.22, 0.6)]) * sw
        mix += _pan(voice * 0.40, pan_p)
    mix = _room_reflect(mix, wet=0.24)
    return _soft_master(mix, drive=1.15, ceiling=0.78)


def main() -> None:
    DEST.mkdir(exist_ok=True)
    render_ogg("tap", build_ui_click(680.0, 1040.0, 0.09, 0.022, 0.62))
    render_ogg("back", build_ui_click(640.0, 380.0, 0.15, 0.045, 0.58))
    render_ogg("focus", build_ui_click(920.0, 1180.0, 0.06, 0.014, 0.38))
    render_ogg("tab", build_ui_click(540.0, 810.0, 0.12, 0.032, 0.54))
    render_ogg("tick", build_tick())
    render_ogg("shift", build_shift())
    render_ogg("miss", build_miss())
    render_ogg("star", build_star())
    render_ogg("heal", build_heal())

    # 10-step ascending pentatonic combo impacts (C5 pentatonic across 2 octaves)
    pentatonic_semis = (0, 2, 4, 7, 9, 12, 14, 16, 19, 21)
    for idx, semi in enumerate(pentatonic_semis):
        ratio = 2.0 ** (semi / 12.0)
        name = "shatter" if idx == 0 else f"shatter_{idx + 1:02d}"
        render_ogg(name, build_shatter(ratio, seed=500 + idx))

    render_ogg("shatter_shield", build_shatter_shield())
    print(f"Rendered 20 SFX into {DEST}")


if __name__ == "__main__":
    main()
