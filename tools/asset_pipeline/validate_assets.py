#!/usr/bin/env python3
"""Validate all generated HD sprites, flora tiles, and normal maps."""

from __future__ import annotations

import pathlib
import sys
from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parents[2]
SPRITE_DIR = ROOT / "assets" / "sprites"

REQUIRED = [
    "sabreman_walk1", "sabreman_walk2", "sabreman_attack", "sabreman_sit",
    "sabreman_n_walk1", "sabreman_n_walk2",
    "sabreman_s_walk1", "sabreman_s_walk2",
    "sabreman_ne_walk1", "sabreman_ne_walk2",
    "sabreman_se_walk1", "sabreman_se_walk2",
    "wulf", "rhino", "hippo", "tribesman", "guardian", "fire",
    "orchid_white", "orchid_cyan", "orchid_red", "orchid_purple", "orchid_yellow",
    "amulet_0", "amulet_1", "amulet_2", "amulet_3", "treasure", "extra_life",
] + [f"nasty_{i}" for i in range(14)]


def main() -> int:
    if not SPRITE_DIR.exists():
        print(f"ERROR: Missing {SPRITE_DIR}", file=sys.stderr)
        return 1
    for name in REQUIRED:
        albedo = SPRITE_DIR / f"{name}.png"
        normal = SPRITE_DIR / f"{name}_n.png"
        if not albedo.exists() or not normal.exists():
            print(f"ERROR: Missing sprite or normal map for {name}", file=sys.stderr)
            return 1
        img = Image.open(albedo)
        if img.width < 32 or img.height < 32:
            print(f"ERROR: Invalid dimensions for {albedo}", file=sys.stderr)
            return 1
    flora_count = len([p for p in SPRITE_DIR.glob("flora_0x*.png") if not p.name.endswith("_n.png")])
    if flora_count != 41:
        print(f"ERROR: Expected 41 flora tiles, found {flora_count}", file=sys.stderr)
        return 1
    print(f"[OK] Validated {len(REQUIRED)} actor/pickup sprites + {flora_count} flora tiles (with *_n.png normal maps).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
