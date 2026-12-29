#!/usr/bin/env python3
"""Procedural 2x-supersampled cute cartoon sprite illustrator for Sabre Wulf Reimagined.

Generates expressive, ink-outlined cartoon sprites with big expressive eyes,
warm organic shading, and classic Ultimate/Rare charm for Sabreman, all Immortals,
5 distinct Orchids, Amulet quadrants, Treasures, Extra Life, and 14 Nasty species.
"""

from __future__ import annotations

import math
import pathlib
import sys
from PIL import Image, ImageDraw

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT_DIR = ROOT / "assets" / "sprites"

INK = (22, 18, 20, 255)
WHITE = (252, 250, 244, 255)


def new_canvas(size: int = 256) -> tuple[Image.Image, ImageDraw.ImageDraw]:
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


def save_supersampled(img: Image.Image, name: str, target_size: int = 128) -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    out = img.resize((target_size, target_size), Image.Resampling.LANCZOS)
    out.save(OUT_DIR / f"{name}.png", "PNG")


def draw_outlined_ellipse(d: ImageDraw.ImageDraw, bbox: tuple, fill: tuple, width: int = 6) -> None:
    d.ellipse(bbox, fill=fill, outline=INK, width=width)


def draw_outlined_poly(d: ImageDraw.ImageDraw, pts: list[tuple], fill: tuple, width: int = 6) -> None:
    d.polygon(pts, fill=fill, outline=INK, width=width)


def draw_cute_eye(d: ImageDraw.ImageDraw, cx: float, cy: float, r: float = 13, pupil_dx: float = 3, iris: tuple = (35, 30, 35, 255)) -> None:
    d.ellipse((cx - r, cy - r * 1.15, cx + r, cy + r * 1.15), fill=WHITE, outline=INK, width=4)
    pr = r * 0.52
    px = cx + pupil_dx
    py = cy + 1
    d.ellipse((px - pr, py - pr, px + pr, py + pr), fill=iris)
    sr = max(2.5, r * 0.24)
    d.ellipse((px - pr * 0.45 - sr * 0.5, py - pr * 0.45 - sr * 0.5, px - pr * 0.45 + sr * 0.5, py - pr * 0.45 + sr * 0.5), fill=WHITE)


def build_sabreman(pose: str, atk_frame: int = 0) -> None:
    img, d = new_canvas(256)
    y_off = 26 if pose == "sit" else 0

    # Back leg + cute cartoon boots/feet
    if pose == "walk1":
        draw_outlined_ellipse(d, (88, 174, 118, 212), (104, 62, 34, 255), 6)
        draw_outlined_ellipse(d, (82, 198, 134, 228), (138, 82, 42, 255), 6)
        draw_outlined_ellipse(d, (132, 168, 162, 206), (124, 76, 42, 255), 6)
        draw_outlined_ellipse(d, (128, 192, 182, 222), (154, 94, 48, 255), 6)
    elif pose == "walk2":
        draw_outlined_ellipse(d, (98, 172, 128, 210), (104, 62, 34, 255), 6)
        draw_outlined_ellipse(d, (96, 196, 146, 226), (138, 82, 42, 255), 6)
        draw_outlined_ellipse(d, (124, 172, 154, 210), (124, 76, 42, 255), 6)
        draw_outlined_ellipse(d, (122, 196, 174, 226), (154, 94, 48, 255), 6)
    elif pose == "sit":
        draw_outlined_ellipse(d, (120, 186, 172, 222), (138, 82, 42, 255), 6)
        draw_outlined_ellipse(d, (96, 192, 148, 226), (114, 68, 38, 255), 6)
    else:
        draw_outlined_ellipse(d, (88, 172, 118, 210), (104, 62, 34, 255), 6)
        draw_outlined_ellipse(d, (84, 196, 136, 226), (138, 82, 42, 255), 6)
        draw_outlined_ellipse(d, (134, 172, 164, 210), (124, 76, 42, 255), 6)
        draw_outlined_ellipse(d, (132, 196, 184, 226), (154, 94, 48, 255), 6)

    # Chubby safari tunic
    draw_outlined_ellipse(d, (82, 118 + y_off, 170, 194 + y_off), (206, 172, 102, 255), 6)
    # Tunic highlight
    d.arc((90, 126 + y_off, 162, 186 + y_off), 200, 320, fill=(235, 208, 142, 255), width=5)
    # Leather belt + brass buckle
    d.rectangle((84, 156 + y_off, 168, 172 + y_off), fill=(112, 64, 32, 255), outline=INK, width=4)
    d.rectangle((124, 154 + y_off, 144, 174 + y_off), fill=(242, 198, 56, 255), outline=INK, width=4)

    # Cute round head
    draw_outlined_ellipse(d, (84, 54 + y_off, 168, 134 + y_off), (246, 196, 156, 255), 6)
    # Rosy cheek
    d.ellipse((118, 96 + y_off, 136, 110 + y_off), fill=(242, 142, 132, 190))
    # Big expressive cartoon eyes
    draw_cute_eye(d, 136, 86 + y_off, 11, 3)
    draw_cute_eye(d, 154, 86 + y_off, 10, 3)
    # Cute round nose
    draw_outlined_ellipse(d, (152, 88 + y_off, 172, 106 + y_off), (242, 168, 132, 255), 4)
    # Bushy brown mustache
    draw_outlined_ellipse(d, (124, 102 + y_off, 154, 122 + y_off), (118, 66, 36, 255), 4)
    draw_outlined_ellipse(d, (144, 102 + y_off, 172, 120 + y_off), (118, 66, 36, 255), 4)

    # Iconic oversized tilted pith helmet
    draw_outlined_ellipse(d, (78, 26 + y_off, 168, 82 + y_off), (246, 238, 208, 255), 6)
    d.ellipse((94, 34 + y_off, 144, 58 + y_off), fill=(255, 252, 238, 255))
    # Helmet band
    d.arc((80, 52 + y_off, 166, 80 + y_off), 10, 170, fill=(168, 122, 62, 255), width=8)
    # Helmet brim
    draw_outlined_ellipse(d, (64, 58 + y_off, 182, 82 + y_off), (236, 224, 186, 255), 5)

    # Sabre arm & gleaming curved blade (4-frame downswing -> upswing recovery with subtle behind-blade shadow swoosh)
    if pose == "attack":
        if atk_frame == 0:
            # High wind-up starting downswing: subtle shadow trail behind (above) blade
            d.arc((89, 55, 241, 207), -78, -48, fill=(20, 32, 38, 65), width=10)
            d.arc((95, 61, 235, 201), -74, -50, fill=(195, 212, 222, 45), width=4)
            draw_outlined_ellipse(d, (132, 118, 170, 146), (206, 172, 102, 255), 5)
            draw_outlined_poly(d, [(162, 126), (218, 66), (228, 78), (170, 136)], (220, 236, 248, 255), 5)
            d.ellipse((156, 122, 174, 140), fill=(242, 198, 56, 255), outline=INK, width=4)
        elif atk_frame == 1:
            # Mid-air downward slash: subtle shadow trail strictly above blade
            d.arc((94, 68, 242, 216), -58, -18, fill=(20, 32, 38, 75), width=12)
            d.arc((100, 74, 236, 210), -54, -20, fill=(195, 212, 222, 50), width=5)
            draw_outlined_ellipse(d, (134, 128, 174, 156), (206, 172, 102, 255), 5)
            draw_outlined_poly(d, [(168, 136), (242, 112), (240, 132), (168, 148)], (220, 236, 248, 255), 5)
            d.rectangle((164, 130, 174, 152), fill=(242, 198, 56, 255), outline=INK, width=4)
        elif atk_frame == 2:
            # Full horizontal lunge (end of downswing): subtle shadow trail strictly above blade
            d.arc((96, 76, 244, 224), -38, 3, fill=(20, 32, 38, 75), width=12)
            d.arc((102, 82, 238, 218), -34, 1, fill=(195, 212, 222, 50), width=5)
            draw_outlined_ellipse(d, (136, 136, 176, 162), (206, 172, 102, 255), 5)
            draw_outlined_poly(d, [(170, 144), (248, 148), (240, 166), (170, 156)], (220, 236, 248, 255), 5)
            d.rectangle((166, 138, 176, 160), fill=(242, 198, 56, 255), outline=INK, width=4)
        else:
            # Low follow-through swinging back up: subtle shadow trail strictly below blade
            d.arc((89, 81, 233, 225), 40, 76, fill=(20, 32, 38, 68), width=10)
            d.arc((95, 87, 227, 219), 42, 72, fill=(195, 212, 222, 45), width=4)
            draw_outlined_ellipse(d, (132, 140, 170, 166), (206, 172, 102, 255), 5)
            draw_outlined_poly(d, [(164, 148), (224, 192), (212, 204), (158, 158)], (220, 236, 248, 255), 5)
            d.ellipse((158, 144, 176, 162), fill=(242, 198, 56, 255), outline=INK, width=4)
    else:
        draw_outlined_ellipse(d, (124, 128 + y_off, 162, 158 + y_off), (206, 172, 102, 255), 5)
        draw_outlined_poly(d, [(154, 134 + y_off), (188, 86 + y_off), (198, 94 + y_off), (162, 144 + y_off)], (220, 236, 248, 255), 5)
        d.ellipse((148, 134 + y_off, 166, 152 + y_off), fill=(242, 198, 56, 255), outline=INK, width=4)

    if pose == "attack":
        if atk_frame == 0:
            save_supersampled(img, "sabreman_attack")
        save_supersampled(img, f"sabreman_attack_{atk_frame}")
    else:
        save_supersampled(img, f"sabreman_{pose}")


def build_sabreman_dead() -> None:
    """Sabreman fallen flat on his back/side with dizzy X eyes and knocked-off pith helmet."""
    img, d = new_canvas(256)
    # Dropped sabre on the forest floor below him
    draw_outlined_poly(d, [(96, 198), (156, 206), (154, 218), (94, 208)], (220, 236, 248, 255), 5)
    d.ellipse((88, 194, 104, 210), fill=(242, 198, 56, 255), outline=INK, width=4)

    # Boots sticking out on the right
    draw_outlined_ellipse(d, (176, 124, 212, 152), (104, 62, 34, 255), 6)
    draw_outlined_ellipse(d, (196, 114, 228, 162), (138, 82, 42, 255), 6)
    draw_outlined_ellipse(d, (172, 152, 208, 180), (124, 76, 42, 255), 6)
    draw_outlined_ellipse(d, (194, 144, 226, 192), (154, 94, 48, 255), 6)

    # Horizontal safari tunic + belt
    draw_outlined_ellipse(d, (112, 116, 190, 186), (206, 172, 102, 255), 6)
    d.rectangle((146, 118, 162, 184), fill=(112, 64, 32, 255), outline=INK, width=4)
    d.rectangle((144, 142, 164, 160), fill=(242, 198, 56, 255), outline=INK, width=4)

    # Fallen head on the left
    draw_outlined_ellipse(d, (54, 114, 126, 186), (246, 196, 156, 255), 6)
    # Dizzy X eyes
    for ex, ey in [(84, 134), (102, 140)]:
        d.line([(ex - 6, ey - 6), (ex + 6, ey + 6)], fill=INK, width=4)
        d.line([(ex - 6, ey + 6), (ex + 6, ey - 6)], fill=INK, width=4)
    # Mustache
    draw_outlined_ellipse(d, (76, 152, 100, 168), (118, 66, 36, 255), 4)
    draw_outlined_ellipse(d, (92, 156, 114, 172), (118, 66, 36, 255), 4)

    # Knocked-off pith helmet resting behind head
    draw_outlined_ellipse(d, (22, 122, 68, 176), (246, 238, 208, 255), 5)
    draw_outlined_ellipse(d, (46, 108, 68, 190), (236, 224, 186, 255), 5)

    save_supersampled(img, "sabreman_dead")


def build_sabreman_dir(pose: str, direction: str) -> None:
    """Build 2x-supersampled directional walk frames for N, S, NE, SE (NW/SW use flip_h)."""
    img, d = new_canvas(256)
    step = 0 if pose == "walk1" else 1

    if direction == "n":
        # Sabre held behind right shoulder
        draw_outlined_poly(d, [(154, 132), (190, 78), (200, 86), (164, 142)], (220, 236, 248, 255), 5)
        d.ellipse((148, 130, 166, 148), fill=(242, 198, 56, 255), outline=INK, width=4)
        # Boots (back view, alternating stride)
        ly = 0 if step == 0 else -8
        ry = -8 if step == 0 else 0
        draw_outlined_ellipse(d, (90, 172 + ly, 120, 210 + ly), (104, 62, 34, 255), 6)
        draw_outlined_ellipse(d, (86, 196 + ly, 124, 224 + ly), (138, 82, 42, 255), 6)
        draw_outlined_ellipse(d, (136, 172 + ry, 166, 210 + ry), (124, 76, 42, 255), 6)
        draw_outlined_ellipse(d, (132, 196 + ry, 170, 224 + ry), (154, 94, 48, 255), 6)
        # Back of safari tunic + belt
        draw_outlined_ellipse(d, (82, 118, 174, 194), (206, 172, 102, 255), 6)
        d.arc((92, 128, 164, 184), 205, 335, fill=(186, 152, 86, 255), width=5)
        d.rectangle((84, 156, 172, 172), fill=(112, 64, 32, 255), outline=INK, width=4)
        # Back of head + ears
        draw_outlined_ellipse(d, (78, 80, 96, 104), (242, 178, 142, 255), 4)
        draw_outlined_ellipse(d, (160, 80, 178, 104), (242, 178, 142, 255), 4)
        draw_outlined_ellipse(d, (88, 56, 168, 132), (246, 196, 156, 255), 6)
        draw_outlined_ellipse(d, (92, 84, 164, 130), (118, 66, 36, 255), 4)
        # Back of pith helmet + full brim
        draw_outlined_ellipse(d, (80, 26, 176, 84), (246, 238, 208, 255), 6)
        d.ellipse((96, 34, 154, 58), fill=(255, 252, 238, 255))
        d.arc((82, 52, 174, 82), 10, 170, fill=(168, 122, 62, 255), width=8)
        draw_outlined_ellipse(d, (66, 60, 190, 88), (236, 224, 186, 255), 5)

    elif direction == "s":
        # Boots (front view, alternating stride)
        ly = 4 if step == 0 else -6
        ry = -6 if step == 0 else 4
        draw_outlined_ellipse(d, (90, 172 + ly, 120, 210 + ly), (104, 62, 34, 255), 6)
        draw_outlined_ellipse(d, (84, 198 + ly, 124, 228 + ly), (138, 82, 42, 255), 6)
        draw_outlined_ellipse(d, (136, 172 + ry, 166, 210 + ry), (124, 76, 42, 255), 6)
        draw_outlined_ellipse(d, (132, 198 + ry, 172, 228 + ry), (154, 94, 48, 255), 6)
        # Front of safari tunic + centered brass buckle
        draw_outlined_ellipse(d, (82, 118, 174, 194), (206, 172, 102, 255), 6)
        d.arc((92, 126, 164, 186), 210, 330, fill=(235, 208, 142, 255), width=5)
        d.rectangle((84, 156, 172, 172), fill=(112, 64, 32, 255), outline=INK, width=4)
        d.rectangle((118, 154, 138, 174), fill=(242, 198, 56, 255), outline=INK, width=4)
        # Front-facing head
        draw_outlined_ellipse(d, (86, 54, 170, 134), (246, 196, 156, 255), 6)
        d.ellipse((96, 98, 114, 112), fill=(242, 142, 132, 190))
        d.ellipse((142, 98, 160, 112), fill=(242, 142, 132, 190))
        draw_cute_eye(d, 114, 86, 11, 0)
        draw_cute_eye(d, 142, 86, 11, 0)
        draw_outlined_ellipse(d, (120, 90, 136, 108), (242, 168, 132, 255), 4)
        draw_outlined_ellipse(d, (98, 104, 128, 122), (118, 66, 36, 255), 4)
        draw_outlined_ellipse(d, (128, 104, 158, 122), (118, 66, 36, 255), 4)
        # Front pith helmet
        draw_outlined_ellipse(d, (80, 26, 176, 82), (246, 238, 208, 255), 6)
        d.ellipse((98, 34, 156, 58), fill=(255, 252, 238, 255))
        d.arc((82, 52, 174, 80), 10, 170, fill=(168, 122, 62, 255), width=8)
        draw_outlined_ellipse(d, (66, 58, 190, 82), (236, 224, 186, 255), 5)
        # Sabre held at his right side
        draw_outlined_ellipse(d, (150, 128, 184, 156), (206, 172, 102, 255), 5)
        draw_outlined_poly(d, [(172, 140), (196, 188), (184, 194), (162, 146)], (220, 236, 248, 255), 5)
        d.ellipse((160, 136, 178, 154), fill=(242, 198, 56, 255), outline=INK, width=4)

    elif direction == "ne":
        # Sabre angled up-right behind shoulder
        draw_outlined_poly(d, [(154, 132), (196, 80), (206, 90), (162, 142)], (220, 236, 248, 255), 5)
        d.ellipse((148, 130, 166, 148), fill=(242, 198, 56, 255), outline=INK, width=4)
        # Boots (3/4 back-right stride)
        if step == 0:
            draw_outlined_ellipse(d, (88, 174, 118, 212), (104, 62, 34, 255), 6)
            draw_outlined_ellipse(d, (84, 198, 130, 228), (138, 82, 42, 255), 6)
            draw_outlined_ellipse(d, (134, 166, 164, 204), (124, 76, 42, 255), 6)
            draw_outlined_ellipse(d, (130, 190, 178, 220), (154, 94, 48, 255), 6)
        else:
            draw_outlined_ellipse(d, (98, 168, 128, 206), (104, 62, 34, 255), 6)
            draw_outlined_ellipse(d, (96, 192, 142, 222), (138, 82, 42, 255), 6)
            draw_outlined_ellipse(d, (124, 174, 154, 212), (124, 76, 42, 255), 6)
            draw_outlined_ellipse(d, (122, 198, 170, 228), (154, 94, 48, 255), 6)
        # 3/4 back-right tunic + belt
        draw_outlined_ellipse(d, (82, 118, 172, 194), (206, 172, 102, 255), 6)
        d.arc((90, 126, 162, 186), 205, 325, fill=(186, 152, 86, 255), width=5)
        d.rectangle((84, 156, 170, 172), fill=(112, 64, 32, 255), outline=INK, width=4)
        # 3/4 back-right head (no front eyes, ear + cheek silhouette)
        draw_outlined_ellipse(d, (86, 54, 168, 132), (246, 196, 156, 255), 6)
        draw_outlined_ellipse(d, (86, 82, 142, 128), (118, 66, 36, 255), 4)
        draw_outlined_ellipse(d, (112, 84, 130, 106), (242, 178, 142, 255), 4)
        # Pith helmet angled back-right
        draw_outlined_ellipse(d, (78, 26, 170, 84), (246, 238, 208, 255), 6)
        d.ellipse((94, 34, 148, 58), fill=(255, 252, 238, 255))
        d.arc((80, 52, 168, 82), 10, 170, fill=(168, 122, 62, 255), width=8)
        draw_outlined_ellipse(d, (64, 58, 184, 86), (236, 224, 186, 255), 5)

    elif direction == "se":
        # Boots (3/4 front-right stride)
        if step == 0:
            draw_outlined_ellipse(d, (88, 174, 118, 212), (104, 62, 34, 255), 6)
            draw_outlined_ellipse(d, (84, 198, 132, 228), (138, 82, 42, 255), 6)
            draw_outlined_ellipse(d, (132, 168, 162, 206), (124, 76, 42, 255), 6)
            draw_outlined_ellipse(d, (130, 192, 178, 222), (154, 94, 48, 255), 6)
        else:
            draw_outlined_ellipse(d, (98, 170, 128, 208), (104, 62, 34, 255), 6)
            draw_outlined_ellipse(d, (96, 194, 142, 224), (138, 82, 42, 255), 6)
            draw_outlined_ellipse(d, (124, 174, 154, 212), (124, 76, 42, 255), 6)
            draw_outlined_ellipse(d, (122, 198, 172, 228), (154, 94, 48, 255), 6)
        # 3/4 front-right tunic + buckle shifted slightly right
        draw_outlined_ellipse(d, (82, 118, 172, 194), (206, 172, 102, 255), 6)
        d.arc((90, 126, 162, 186), 205, 325, fill=(235, 208, 142, 255), width=5)
        d.rectangle((84, 156, 170, 172), fill=(112, 64, 32, 255), outline=INK, width=4)
        d.rectangle((128, 154, 148, 174), fill=(242, 198, 56, 255), outline=INK, width=4)
        # 3/4 front-right head
        draw_outlined_ellipse(d, (84, 54, 168, 134), (246, 196, 156, 255), 6)
        d.ellipse((110, 96, 128, 110), fill=(242, 142, 132, 190))
        draw_cute_eye(d, 126, 86, 11, 2)
        draw_cute_eye(d, 148, 86, 10, 2)
        draw_outlined_ellipse(d, (140, 88, 158, 106), (242, 168, 132, 255), 4)
        draw_outlined_ellipse(d, (114, 102, 142, 122), (118, 66, 36, 255), 4)
        draw_outlined_ellipse(d, (136, 102, 164, 120), (118, 66, 36, 255), 4)
        # Pith helmet
        draw_outlined_ellipse(d, (78, 26, 170, 82), (246, 238, 208, 255), 6)
        d.ellipse((94, 34, 146, 58), fill=(255, 252, 238, 255))
        d.arc((80, 52, 168, 80), 10, 170, fill=(168, 122, 62, 255), width=8)
        draw_outlined_ellipse(d, (64, 58, 184, 82), (236, 224, 186, 255), 5)
        # Sabre held forward-right
        draw_outlined_ellipse(d, (130, 128, 166, 158), (206, 172, 102, 255), 5)
        draw_outlined_poly(d, [(158, 136), (196, 100), (206, 110), (166, 146)], (220, 236, 248, 255), 5)
        d.ellipse((152, 134, 170, 152), fill=(242, 198, 56, 255), outline=INK, width=4)

    save_supersampled(img, f"sabreman_{direction}_{pose}")


def build_rhino() -> None:
    img, d = new_canvas(256)
    # Legs
    draw_outlined_ellipse(d, (54, 162, 92, 212), (104, 118, 136, 255), 6)
    draw_outlined_ellipse(d, (138, 162, 176, 212), (104, 118, 136, 255), 6)
    # Chubby armoured body
    draw_outlined_ellipse(d, (36, 82, 186, 188), (132, 148, 168, 255), 6)
    d.arc((50, 92, 170, 154), 195, 345, fill=(176, 192, 212, 255), width=8)
    # Cute ear
    draw_outlined_ellipse(d, (136, 62, 162, 96), (132, 148, 168, 255), 5)
    # Big head/snout
    draw_outlined_ellipse(d, (142, 90, 224, 166), (146, 162, 182, 255), 6)
    # Cute curved ivory horn
    draw_outlined_poly(d, [(196, 108), (234, 62), (218, 118)], (248, 240, 212, 255), 5)
    draw_outlined_poly(d, [(180, 108), (198, 84), (196, 114)], (248, 240, 212, 255), 4)
    # Big cartoon eye + smile
    draw_cute_eye(d, 172, 118, 14, 4)
    d.arc((184, 134, 218, 156), 10, 145, fill=INK, width=4)
    save_supersampled(img, "rhino")


def build_hippo() -> None:
    img, d = new_canvas(256)
    draw_outlined_ellipse(d, (56, 164, 96, 212), (112, 128, 164, 255), 6)
    draw_outlined_ellipse(d, (140, 164, 180, 212), (112, 128, 164, 255), 6)
    draw_outlined_ellipse(d, (34, 78, 188, 188), (136, 152, 192, 255), 6)
    draw_outlined_ellipse(d, (138, 64, 162, 92), (136, 152, 192, 255), 5)
    # Big chunky pink-purple snout
    draw_outlined_ellipse(d, (144, 88, 232, 174), (168, 162, 198, 255), 6)
    d.ellipse((202, 116, 214, 128), fill=INK)
    d.ellipse((184, 118, 194, 128), fill=INK)
    # Cute tooth
    draw_outlined_poly(d, [(188, 154), (198, 138), (208, 154)], WHITE, 4)
    draw_cute_eye(d, 168, 108, 14, 4)
    save_supersampled(img, "hippo")


def build_wulf() -> None:
    img, d = new_canvas(256)
    # Bushy tail
    draw_outlined_poly(d, [(24, 124), (72, 104), (66, 146)], (74, 52, 118, 255), 5)
    # Legs
    draw_outlined_ellipse(d, (62, 160, 96, 212), (62, 44, 102, 255), 6)
    draw_outlined_ellipse(d, (142, 160, 176, 212), (62, 44, 102, 255), 6)
    # Body + silver mane ruff
    draw_outlined_ellipse(d, (46, 92, 178, 180), (74, 52, 118, 255), 6)
    draw_outlined_poly(d, [(120, 74), (164, 54), (178, 104), (156, 146), (118, 128)], (196, 206, 224, 255), 5)
    # Wolf head + ears + snout
    draw_outlined_poly(d, [(136, 80), (146, 34), (170, 72)], (74, 52, 118, 255), 5)
    draw_outlined_poly(d, [(164, 78), (184, 34), (196, 80)], (74, 52, 118, 255), 5)
    draw_outlined_ellipse(d, (134, 68, 224, 142), (86, 62, 136, 255), 6)
    # Glowing crimson eyes & fangs
    draw_cute_eye(d, 176, 94, 13, 3, (220, 32, 42, 255))
    draw_outlined_poly(d, [(190, 126), (198, 146), (206, 126)], WHITE, 3)
    draw_outlined_poly(d, [(208, 124), (216, 142), (222, 124)], WHITE, 3)
    d.ellipse((214, 96, 228, 108), fill=INK)
    save_supersampled(img, "wulf")


def build_tribesman() -> None:
    img, d = new_canvas(256)
    # Legs & rounded cartoon feet
    draw_outlined_ellipse(d, (92, 168, 122, 210), (152, 88, 44, 255), 6)
    draw_outlined_ellipse(d, (84, 196, 128, 224), (174, 102, 54, 255), 6)
    draw_outlined_ellipse(d, (134, 168, 164, 210), (152, 88, 44, 255), 6)
    draw_outlined_ellipse(d, (130, 196, 174, 224), (174, 102, 54, 255), 6)
    # Left arm (back/side)
    draw_outlined_ellipse(d, (64, 128, 102, 154), (168, 96, 48, 255), 5)
    draw_outlined_ellipse(d, (56, 138, 80, 162), (186, 106, 52, 255), 5)
    # Torso
    draw_outlined_ellipse(d, (88, 112, 168, 186), (186, 106, 52, 255), 6)
    # Feather headdress
    draw_outlined_poly(d, [(114, 56), (94, 18), (128, 46)], (232, 58, 52, 255), 4)
    draw_outlined_poly(d, [(128, 52), (128, 12), (142, 52)], (246, 198, 46, 255), 4)
    draw_outlined_poly(d, [(142, 56), (164, 18), (154, 62)], (46, 186, 112, 255), 4)
    # Ceremonial mask
    draw_outlined_ellipse(d, (86, 48, 170, 128), (224, 154, 72, 255), 6)
    draw_cute_eye(d, 112, 84, 12, 0)
    draw_cute_eye(d, 146, 84, 12, 0)
    d.arc((108, 102, 148, 120), 10, 170, fill=INK, width=5)
    # Spear
    d.line((182, 42, 182, 216), fill=(116, 72, 34, 255), width=10)
    draw_outlined_poly(d, [(170, 48), (182, 16), (194, 48)], (218, 232, 242, 255), 4)
    # Right arm & hand gripping the spear
    draw_outlined_ellipse(d, (152, 126, 186, 152), (168, 96, 48, 255), 5)
    draw_outlined_ellipse(d, (170, 126, 196, 152), (186, 106, 52, 255), 5)
    save_supersampled(img, "tribesman")


def build_guardian() -> None:
    img, d = new_canvas(256)
    # Mossy stone totem
    draw_outlined_ellipse(d, (62, 106, 194, 224), (78, 114, 88, 255), 6)
    draw_outlined_ellipse(d, (66, 40, 190, 148), (96, 138, 106, 255), 6)
    # Vine beard / crown
    draw_outlined_ellipse(d, (72, 28, 118, 64), (42, 158, 72, 255), 4)
    draw_outlined_ellipse(d, (138, 28, 184, 64), (42, 158, 72, 255), 4)
    draw_cute_eye(d, 104, 92, 14, 0, (42, 224, 168, 255))
    draw_cute_eye(d, 152, 92, 14, 0, (42, 224, 168, 255))
    d.rectangle((96, 118, 160, 132), fill=(32, 46, 36, 255), outline=INK, width=4)
    save_supersampled(img, "guardian")


def _flame_tongue_poly(cx: float, base_y: float, tip_x: float, tip_y: float, half_w: float, sway: float) -> list[tuple]:
    """Generate a smooth curved flame silhouette using cubic-like sampling."""
    pts_l: list[tuple] = []
    pts_r: list[tuple] = []
    steps = 16
    for i in range(steps + 1):
        t = float(i) / float(steps)
        y = base_y + (tip_y - base_y) * t
        # Teardrop width profile + S-curve sway
        w = half_w * math.sin(math.pi * (1.0 - t) ** 0.75) * (1.0 - t * 0.65)
        center = cx + (tip_x - cx) * (t ** 1.3) + sway * math.sin(t * math.pi * 1.6)
        pts_l.append((center - w, y))
        pts_r.append((center + w, y))
    return pts_l + list(reversed(pts_r))


def build_fire(frame: int = 0) -> None:
    img, d = new_canvas(256)
    sway = (-14.0, 4.0, 14.0)[frame % 3]
    tip_x = 128 + (-12, 8, 16)[frame % 3]

    # Outer crimson-orange main flame + side licking tongues
    main_pts = _flame_tongue_poly(128, 218, tip_x, 26, 74, sway)
    side_l = _flame_tongue_poly(88, 202, 58 + frame * 5, 88, 32, -sway * 0.5)
    side_r = _flame_tongue_poly(168, 202, 198 - frame * 5, 92, 32, sway * 0.5)
    draw_outlined_poly(d, side_l, (238, 72, 24, 255), 5)
    draw_outlined_poly(d, side_r, (238, 72, 24, 255), 5)
    draw_outlined_poly(d, main_pts, (246, 98, 28, 255), 6)

    # Middle golden-amber flame
    mid_pts = _flame_tongue_poly(128, 208, 128 + sway * 0.6, 62, 50, sway * 0.7)
    d.polygon(mid_pts, fill=(252, 188, 44, 255))

    # Bright white-gold core + cute eyes
    core_pts = _flame_tongue_poly(128, 198, 128 + sway * 0.3, 112, 30, sway * 0.3)
    d.polygon(core_pts, fill=(255, 246, 182, 255))
    draw_cute_eye(d, 108, 152, 10, 2)
    draw_cute_eye(d, 148, 152, 10, -2)

    # Floating ember sparks
    for sx, sy in [(84 + frame * 10, 56), (166 - frame * 8, 42)]:
        d.ellipse((sx - 6, sy - 6, sx + 6, sy + 6), fill=(252, 218, 64, 255), outline=INK, width=2)

    suffix = "" if frame == 0 else f"_{frame}"
    save_supersampled(img, f"fire{suffix}")


def build_orchid(variant: str, col: tuple, core_col: tuple) -> None:
    img, d = new_canvas(192)
    # Stem + cute leaves
    d.line((96, 96, 96, 176), fill=(42, 148, 62, 255), width=12)
    draw_outlined_ellipse(d, (54, 134, 98, 164), (54, 174, 72, 255), 4)
    draw_outlined_ellipse(d, (94, 126, 138, 156), (54, 174, 72, 255), 4)
    petals = 6 if variant == "white" else (4 if variant == "cyan" else (5 if variant == "red" else (7 if variant == "purple" else 8)))
    for i in range(petals):
        ang = (2.0 * math.pi * i) / petals
        px = 96 + math.cos(ang) * 42
        py = 80 + math.sin(ang) * 42
        draw_outlined_ellipse(d, (px - 26, py - 26, px + 26, py + 26), col, 5)
    draw_outlined_ellipse(d, (68, 52, 124, 108), core_col, 5)
    save_supersampled(img, f"orchid_{variant}", 96)


def build_amulet(idx: int) -> None:
    img, d = new_canvas(192)
    draw_outlined_ellipse(d, (28, 28, 164, 164), (242, 196, 52, 255), 6)
    draw_outlined_ellipse(d, (54, 54, 138, 138), (38, 216, 224, 255), 5)
    ang = idx * 0.5 * math.pi
    gx = 96 + math.cos(ang) * 40
    gy = 96 + math.sin(ang) * 40
    d.ellipse((gx - 12, gy - 12, gx + 12, gy + 12), fill=WHITE, outline=INK, width=3)
    save_supersampled(img, f"amulet_{idx}", 96)


def build_pickup(name: str, col: tuple) -> None:
    img, d = new_canvas(192)
    if name == "extra_life":
        draw_outlined_ellipse(d, (54, 86, 138, 164), col, 6)
        draw_outlined_ellipse(d, (58, 30, 134, 102), col, 6)
        draw_cute_eye(d, 80, 66, 9, 0)
        draw_cute_eye(d, 112, 66, 9, 0)
    else:
        draw_outlined_poly(d, [(36, 72), (96, 36), (156, 72), (144, 152), (48, 152)], col, 6)
        d.line((44, 82, 148, 82), fill=INK, width=5)
        draw_outlined_ellipse(d, (84, 72, 108, 96), WHITE, 4)
    save_supersampled(img, name, 96)


def build_nasty(species_id: int, frame: int = 0) -> None:
    img, d = new_canvas(192)
    palettes = [
        (56, 54, 68, 255),     # 0 Spider
        (228, 68, 52, 255),    # 1 Scorpion
        (106, 72, 158, 255),   # 2 Bat
        (46, 198, 92, 255),    # 3 Parrot
        (172, 108, 56, 255),   # 4 Monkey
        (68, 206, 112, 255),   # 5 Lizard
        (42, 184, 78, 255),    # 6 Snake
        (158, 142, 128, 255),  # 7 Rat
        (246, 198, 48, 255),   # 8 Bird
        (78, 212, 64, 255),    # 9 Frog
        (118, 154, 186, 255),  # 10 Mosquito
        (64, 64, 74, 255),     # 11 Skunk
        (206, 82, 58, 255),    # 12 Flea
        (168, 108, 42, 255),   # 13 Earwig
    ]
    col = palettes[species_id % len(palettes)]
    # Wings or high-contrast jointed legs
    if species_id in (2, 3, 8, 10):
        wy = 52 if frame == 0 else 84
        draw_outlined_ellipse(d, (22, wy, 86, wy + 52), (218, 238, 252, 255), 5)
        draw_outlined_ellipse(d, (106, wy, 170, wy + 52), (218, 238, 252, 255), 5)
    else:
        leg_col = (
            min(255, col[0] + 95),
            min(255, col[1] + 95),
            min(255, col[2] + 95),
            255,
        )
        for idx_l, lx in enumerate((46, 74, 118, 146)):
            stride = 8 if ((idx_l + frame) % 2 == 0) else -8
            ex = (lx - 16 if lx < 96 else lx + 16) + stride
            ey = 162 if ((idx_l + frame) % 2 == 0) else 152
            d.line((lx, 124, ex, ey), fill=INK, width=14)
            d.line((lx, 124, ex, ey), fill=leg_col, width=7)
            draw_outlined_ellipse(d, (ex - 7, ey - 8, ex + 7, ey + 6), leg_col, 3)
    # Cute plump body
    by = 50 if frame == 0 else 54
    draw_outlined_ellipse(d, (40, by, 152, by + 98), col, 6)
    d.arc((52, by + 10, 140, by + 68), 195, 345, fill=WHITE, width=4)
    # Big expressive cartoon eyes + cute grin
    draw_cute_eye(d, 76, by + 40, 14, 3)
    draw_cute_eye(d, 116, by + 40, 14, 3)
    d.arc((78, by + 56, 114, by + 78), 15, 165, fill=INK, width=4)
    suffix = "" if frame == 0 else "_1"
    save_supersampled(img, f"nasty_{species_id}{suffix}", 96)


def main() -> int:
    for pose in ("walk1", "walk2", "sit"):
        build_sabreman(pose)
    for direction in ("n", "s", "ne", "se"):
        for pose in ("walk1", "walk2"):
            build_sabreman_dir(pose, direction)
    build_sabreman_dead()
    for af in range(4):
        build_sabreman("attack", af)
    build_rhino()
    build_hippo()
    build_wulf()
    build_tribesman()
    build_guardian()
    for ff in range(3):
        build_fire(ff)
    for var, col, core in [
        ("white", (246, 244, 234, 255), (252, 224, 96, 255)),
        ("cyan", (52, 224, 246, 255), (224, 252, 255, 255)),
        ("red", (242, 58, 68, 255), (252, 206, 72, 255)),
        ("purple", (214, 72, 242, 255), (252, 224, 112, 255)),
        ("yellow", (252, 212, 46, 255), (242, 112, 34, 255)),
    ]:
        build_orchid(var, col, core)
    for i in range(4):
        build_amulet(i)
    build_pickup("treasure", (242, 188, 54, 255))
    build_pickup("extra_life", (228, 52, 68, 255))
    for sp in range(14):
        build_nasty(sp, 0)
        build_nasty(sp, 1)
    print(f"[OK] Generated 49 cute cartoon sprites (including 2-frame Nasties) in {OUT_DIR}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
