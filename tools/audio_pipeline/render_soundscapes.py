#!/usr/bin/env python3
"""Render reactive jungle/lake ambience loops, Wulf tension pulse, and 10 stereo foley SFX."""

from __future__ import annotations

import pathlib
import shutil
import subprocess
import sys
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt

ROOT = pathlib.Path(__file__).resolve().parents[2]
MUSIC_DIR = ROOT / "assets" / "audio" / "music"
SFX_DIR = ROOT / "assets" / "audio" / "sfx"
SAMPLE_RATE = 44100


def pink_noise(n: int, rng: np.random.Generator) -> np.ndarray:
    white = rng.standard_normal(n)
    b, a = butter(2, 0.08, btype="low", output="ba")
    sos = butter(3, [120.0, 4200.0], btype="bandpass", fs=SAMPLE_RATE, output="sos")
    return sosfilt(sos, white)


def save_ogg(stem: str, stereo_f: np.ndarray, out_dir: pathlib.Path) -> None:
    out_dir.mkdir(parents=True, exist_ok=True)
    peak = np.max(np.abs(stereo_f))
    if peak > 1e-6:
        stereo_f = stereo_f / peak * 0.78
    pcm = (np.clip(stereo_f, -1.0, 1.0) * 32767.0).astype(np.int16)
    wav_path = out_dir / f"{stem}.wav"
    ogg_path = out_dir / f"{stem}.ogg"
    wavfile.write(wav_path, SAMPLE_RATE, pcm)
    oggenc = shutil.which("oggenc")
    if oggenc:
        subprocess.run([oggenc, "-Q", "-q", "4", str(wav_path), "-o", str(ogg_path)], check=True)
        wav_path.unlink(missing_ok=True)


def save_wav(stem: str, stereo_f: np.ndarray) -> None:
    SFX_DIR.mkdir(parents=True, exist_ok=True)
    peak = np.max(np.abs(stereo_f))
    if peak > 1e-6:
        stereo_f = stereo_f / peak * 0.85
    pcm = (np.clip(stereo_f, -1.0, 1.0) * 32767.0).astype(np.int16)
    wavfile.write(SFX_DIR / f"{stem}.wav", SAMPLE_RATE, pcm)


def main() -> int:
    rng = np.random.default_rng(1984)

    # 1. 12-second gentle forest ambience (soft low breeze + distant songbirds + subtle leaf rustle)
    dur = 12.0
    n = int(dur * SAMPLE_RATE)
    t = np.arange(n, dtype=np.float64) / SAMPLE_RATE
    # Very gentle low-passed breeze (< 420 Hz)
    sos_wind = butter(3, 420.0, btype="low", fs=SAMPLE_RATE, output="sos")
    breeze_l = sosfilt(sos_wind, rng.standard_normal(n)) * (0.14 + 0.08 * np.sin(2 * np.pi * t / dur))
    breeze_r = sosfilt(sos_wind, rng.standard_normal(n)) * (0.14 + 0.08 * np.sin(2 * np.pi * t / dur + 1.2))

    # Periodic melodic forest bird chirps (panning softly L/R)
    birds_l = np.zeros(n, dtype=np.float64)
    birds_r = np.zeros(n, dtype=np.float64)
    bird_events = [
        (0.8, 2200.0, 2900.0, 0.14, 0.7, 0.3),
        (1.05, 2400.0, 3100.0, 0.12, 0.7, 0.3),
        (3.4, 1850.0, 1450.0, 0.22, 0.25, 0.75),
        (5.6, 2600.0, 3300.0, 0.11, 0.6, 0.4),
        (5.8, 2750.0, 3450.0, 0.10, 0.6, 0.4),
        (8.1, 1950.0, 2550.0, 0.18, 0.35, 0.65),
        (10.3, 2300.0, 1900.0, 0.16, 0.8, 0.2),
    ]
    for start_s, f0, f1, bdur, pan_l, pan_r in bird_events:
        s0 = int(start_s * SAMPLE_RATE)
        bn = int(bdur * SAMPLE_RATE)
        bt = np.arange(bn, dtype=np.float64) / SAMPLE_RATE
        freq_sweep = f0 + (f1 - f0) * (bt / bdur) + 80.0 * np.sin(2 * np.pi * 24.0 * bt)
        phase = 2.0 * np.pi * np.cumsum(freq_sweep) / SAMPLE_RATE
        env = np.sin(np.pi * bt / bdur) ** 1.5
        chirp = np.sin(phase) * env * 0.22
        end = min(n, s0 + bn)
        birds_l[s0:end] += chirp[: end - s0] * pan_l
        birds_r[s0:end] += chirp[: end - s0] * pan_r

    jungle = np.stack([breeze_l + birds_l, breeze_r + birds_r], axis=1)
    save_ogg("jungle_ambience", jungle, MUSIC_DIR)

    # 2. Wulf tension contrabass pulse (4-second seamless loop)
    wn = int(4.0 * SAMPLE_RATE)
    wt = np.arange(wn, dtype=np.float64) / SAMPLE_RATE
    pulse_env = np.exp(-((wt % 0.5) * 6.0))
    bass = np.sin(2 * np.pi * 55.0 * wt) * pulse_env * 0.65 + np.sin(2 * np.pi * 110.0 * wt) * pulse_env * 0.25
    save_ogg("wulf_tension", np.stack([bass, bass], axis=1), MUSIC_DIR)

    # 3. 10 stereo foley SFX
    def make_sfx(sec: float, fn):
        sn = int(sec * SAMPLE_RATE)
        st = np.arange(sn, dtype=np.float64) / SAMPLE_RATE
        mono = fn(st, sn)
        return np.stack([mono, np.roll(mono, 18) * 0.95], axis=1)

    def make_forest_step(seed_off: int, base_hz: float) -> np.ndarray:
        step_rng = np.random.default_rng(1984 + seed_off)
        sec = 0.11
        sn = int(sec * SAMPLE_RATE)
        st = np.arange(sn, dtype=np.float64) / SAMPLE_RATE
        # Soft earthy mossy thud
        thud = np.sin(2.0 * np.pi * (base_hz - 35.0 * st * 8.0) * st) * np.minimum(1.0, st / 0.006) * np.exp(-st * 42.0) * 0.55
        # Subtle warm leaf rustle (gentle 300-1400 Hz band, soft amplitude)
        sos_leaf = butter(2, [300.0, 1400.0], btype="bandpass", fs=SAMPLE_RATE, output="sos")
        crunch_env = np.minimum(1.0, st / 0.012) * np.exp(-st * 34.0) * (0.6 + 0.4 * np.sin(2.0 * np.pi * 45.0 * st))
        leaf = sosfilt(sos_leaf, step_rng.standard_normal(sn)) * crunch_env * 0.32
        mono = (thud + leaf) * 0.45
        return np.stack([mono, np.roll(mono, 12) * 0.96], axis=1)

    save_wav("footstep_1", make_forest_step(1, 95.0))
    save_wav("footstep_2", make_forest_step(2, 86.0))
    save_wav("sabre_swing", make_sfx(0.18, lambda st, sn: (np.sin(2 * np.pi * (1600.0 + 900.0 * st) * st) * 0.4 + pink_noise(sn, rng) * 0.4) * np.exp(-st * 18.0)))
    save_wav("orchid_touch", make_sfx(0.35, lambda st, _sn: np.sin(2 * np.pi * 523.25 * st) * np.exp(-st * 7.0) + 0.5 * np.sin(2 * np.pi * 783.99 * st) * np.exp(-st * 8.0)))
    save_wav("nasty_appear", make_sfx(0.22, lambda st, _sn: np.sin(2 * np.pi * (280.0 + 520.0 * st) * st) * np.exp(-st * 10.0)))
    save_wav("nasty_explode", make_sfx(0.28, lambda st, sn: (pink_noise(sn, rng) * 0.7 + np.sin(2 * np.pi * 95.0 * st) * 0.5) * np.exp(-st * 12.0)))
    save_wav("beast_warble", make_sfx(0.32, lambda st, _sn: np.sin(2 * np.pi * (140.0 + 35.0 * np.sin(2 * np.pi * 18.0 * st)) * st) * np.exp(-st * 6.0)))
    save_wav("flame_crackle", make_sfx(0.25, lambda st, sn: pink_noise(sn, rng) * np.exp(-st * 11.0)))
    save_wav("amulet_chime", make_sfx(0.45, lambda st, _sn: (np.sin(2 * np.pi * 880.0 * st) + 0.6 * np.sin(2 * np.pi * 1318.5 * st)) * np.exp(-st * 5.0)))
    save_wav("pickup_chime", make_sfx(0.30, lambda st, _sn: np.sin(2 * np.pi * 1046.5 * st) * np.exp(-st * 8.0)))
    save_wav("hit_stinger", make_sfx(0.42, lambda st, sn: (np.sin(2 * np.pi * (220.0 - 95.0 * st) * st) * 0.7 + pink_noise(sn, rng) * 0.35) * np.exp(-st * 6.5)))

    print("[OK] Rendered jungle_ambience.ogg, wulf_tension.ogg, and 10 stereo foley WAVs.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
