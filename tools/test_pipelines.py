#!/usr/bin/env python3
"""Pipeline and extracted data integrity tests for Sabre Wulf Reimagined."""

from __future__ import annotations

import json
import pathlib
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
DATA = ROOT / "data"


class TestExtractedData(unittest.TestCase):
    def test_world_map_integrity(self) -> None:
        wm = json.loads((DATA / "world_map.json").read_text(encoding="utf-8"))
        self.assertEqual(len(wm["grid"]), 256)
        self.assertEqual(len(wm["room_templates"]), 48)
        self.assertEqual(len(wm["flora_blocks"]), 41)
        for addr, blk in wm["flora_blocks"].items():
            self.assertEqual(len(blk["pixels"]), blk["height_px"] * blk["width_bytes"], addr)
            self.assertEqual(len(blk["attrs"]), blk["attr_height"] * blk["attr_width"], addr)
        for tid, stamps in enumerate(wm["room_templates"]):
            for s in stamps:
                self.assertIn(s["bg_addr"], wm["flora_blocks"], f"template {tid}")

    def test_sprites_integrity(self) -> None:
        sp_path = DATA / "sprites_classic.json"
        if not sp_path.exists():
            self.skipTest("sprites_classic.json is local-only")
        sp = json.loads(sp_path.read_text(encoding="utf-8"))
        self.assertEqual(len(sp["sprite_table"]), 196)
        for ptr in sp["sprite_table"]:
            self.assertIn(ptr, sp["sprite_blocks"])
        for addr, blk in sp["sprite_blocks"].items():
            self.assertEqual(len(blk["pixels"]), blk["width_bytes"] * blk["height_px"], addr)

    def test_placements_integrity(self) -> None:
        pt = json.loads((DATA / "placement_tables.json").read_text(encoding="utf-8"))
        self.assertEqual(pt["initial_actors"][0]["name"], "sabreman")
        self.assertEqual(pt["initial_actors"][0]["room"], 0xA8)
        self.assertEqual(pt["initial_actors"][11]["name"], "guardian")
        self.assertEqual(pt["initial_actors"][11]["room"], 0x88)
        self.assertEqual(len(pt["amulet_start_sets"]), 8)


if __name__ == "__main__":
    unittest.main()
