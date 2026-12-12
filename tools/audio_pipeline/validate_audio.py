#!/usr/bin/env python3
"""Validate all generated .ogg music/ambience and .wav foley SFX assets."""

from __future__ import annotations

import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
MUSIC_DIR = ROOT / "assets" / "audio" / "music"
SFX_DIR = ROOT / "assets" / "audio" / "sfx"

REQ_MUSIC = ["main_tune.ogg", "start_up_tune.ogg", "poem_tune.ogg", "game_over_tune.ogg", "explore_theme.ogg", "jungle_ambience.ogg", "wulf_tension.ogg"]
REQ_SFX = [
    "footstep_1.wav", "footstep_2.wav", "sabre_swing.wav", "orchid_touch.wav",
    "nasty_appear.wav", "nasty_explode.wav", "beast_warble.wav", "flame_crackle.wav",
    "amulet_chime.wav", "pickup_chime.wav", "hit_stinger.wav",
]


def main() -> int:
    for m in REQ_MUSIC:
        p = MUSIC_DIR / m
        if not p.exists() or p.stat().st_size < 1024:
            print(f"ERROR: Missing or empty music asset: {p}", file=sys.stderr)
            return 1
    for s in REQ_SFX:
        p = SFX_DIR / s
        if not p.exists() or p.stat().st_size < 1024:
            print(f"ERROR: Missing or empty sfx asset: {p}", file=sys.stderr)
            return 1
    print(f"[OK] Validated {len(REQ_MUSIC)} music/ambience .ogg files and {len(REQ_SFX)} stereo .wav SFX.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
