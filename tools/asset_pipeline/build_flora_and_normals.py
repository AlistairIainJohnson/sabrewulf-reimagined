#!/usr/bin/env python3
"""Build organic cartoon jungle botanical flora tiles (leaves, palms, ferns, blooms) + Sobel normal maps."""

from __future__ import annotations

import json
import math
import pathlib
import random
import sys
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt, gaussian_filter

ROOT = pathlib.Path(__file__).resolve().parents[2]
DATA_DIR = ROOT / "data"
SPRITE_DIR = ROOT / "assets" / "sprites"
SCALE = 6

INK = (16, 28, 18, 255)


def draw_cartoon_leaf(
    d: ImageDraw.ImageDraw,
    cx: float,
    cy: float,
    length: float,
    width: float,
    angle: float,
    fill: tuple,
    vein_col: tuple,
) -> None:
    ca, sa = math.cos(angle), math.sin(angle)
    px, py = -sa, ca
    pts = [
        (cx - ca * length * 0.45, cy - sa * length * 0.45),
        (cx - ca * length * 0.1 + px * width, cy - sa * length * 0.1 + py * width),
        (cx + ca * length * 0.55, cy + sa * length * 0.55),
        (cx - ca * length * 0.1 - px * width, cy - sa * length * 0.1 - py * width),
    ]
    d.polygon(pts, fill=fill, outline=INK, width=2)
    d.line(
        [
            (cx - ca * length * 0.35, cy - sa * length * 0.35),
            (cx + ca * length * 0.42, cy + sa * length * 0.42),
        ],
        fill=vein_col,
        width=2,
    )


def build_flora_tiles() -> list[str]:
    wm = json.loads((DATA_DIR / "world_map.json").read_text(encoding="utf-8"))
    SPRITE_DIR.mkdir(parents=True, exist_ok=True)
    generated: list[str] = []

    leaf_palette = [
        ((24, 96, 40, 255), (42, 134, 58, 255)),
        ((32, 124, 50, 255), (68, 168, 74, 255)),
        ((46, 148, 60, 255), (104, 198, 86, 255)),
        ((58, 162, 54, 255), (132, 214, 92, 255)),
        ((28, 108, 66, 255), (56, 152, 92, 255)),
    ]

    for addr, blk in wm["flora_blocks"].items():
        w_px = int(blk["width_px"])
        h_px = int(blk["height_px"])
        w_bytes = int(blk["width_bytes"])
        pixels = blk["pixels"]
        attr_w = int(blk["attr_width"])
        attr_h = int(blk["attr_height"])
        attrs = blk["attrs"]
        if w_px <= 0 or h_px <= 0:
            continue

        solid_mask = np.zeros((h_px, w_px), dtype=np.float32)
        flower_mask = np.zeros((h_px, w_px), dtype=np.float32)
        water_mask = np.zeros((h_px, w_px), dtype=np.float32)

        for y in range(h_px):
            cy = min(attr_h - 1, y >> 3)
            for bx in range(w_bytes):
                bval = int(pixels[y * w_bytes + bx])
                cx = min(attr_w - 1, bx)
                attr = int(attrs[cy * attr_w + cx])
                ink_idx = attr & 0x07
                paper_idx = (attr >> 3) & 0x07
                for bit in range(8):
                    px = bx * 8 + bit
                    is_set = (bval & (0x80 >> bit)) != 0
                    if is_set or paper_idx > 0:
                        solid_mask[y, px] = 1.0
                    if is_set and ink_idx in (2, 3, 6):
                        flower_mask[y, px] = float(ink_idx)
                    if (is_set and ink_idx == 5) or paper_idx == 5:
                        water_mask[y, px] = 1.0

        PAD = 18
        hd_w, hd_h = w_px * SCALE, h_px * SCALE
        out_w, out_h = hd_w + PAD * 2, hd_h + PAD * 2
        rng = random.Random(int(addr, 16))

        up_solid = np.asarray(
            Image.fromarray((solid_mask * 255).astype(np.uint8)).resize((hd_w, hd_h), Image.Resampling.BILINEAR),
            dtype=np.float32,
        ) / 255.0
        # Strong corner rounding + organic sinusoidal edge wobble so paths curve naturally
        up_solid = gaussian_filter(up_solid, sigma=24.0)
        yy, xx = np.mgrid[0:hd_h, 0:hd_w].astype(np.float32)
        phase = (int(addr, 16) % 97) * 0.37
        wobble = 0.14 * np.sin(xx * 0.045 + phase) * np.cos(yy * 0.042 - phase)
        up_solid = np.clip(up_solid + wobble * (up_solid > 0.15) * (up_solid < 0.85), 0.0, 1.0)
        up_water = np.asarray(
            Image.fromarray((water_mask * 255).astype(np.uint8)).resize((hd_w, hd_h), Image.Resampling.BILINEAR),
            dtype=np.float32,
        ) / 255.0

        # Softly feathered interior underbrush + variable forest density field
        solid_px = up_solid >= 0.40
        water_px = solid_px & (up_water > 0.55)
        veg_px = solid_px & (~water_px)
        edge_dist = distance_transform_edt(solid_px).astype(np.float32)
        base_arr = np.zeros((out_h, out_w, 4), dtype=np.uint8)
        veg_alpha = np.clip((edge_dist - 10.0) / 14.0, 0.0, 1.0) * veg_px
        water_alpha = np.clip((edge_dist - 4.0) / 7.0, 0.0, 1.0) * water_px
        base_arr[PAD : PAD + hd_h, PAD : PAD + hd_w][veg_px, 0] = 20
        base_arr[PAD : PAD + hd_h, PAD : PAD + hd_w][veg_px, 1] = 52
        base_arr[PAD : PAD + hd_h, PAD : PAD + hd_w][veg_px, 2] = 26
        base_arr[PAD : PAD + hd_h, PAD : PAD + hd_w][veg_px, 3] = (veg_alpha[veg_px] * 255.0).astype(np.uint8)
        base_arr[PAD : PAD + hd_h, PAD : PAD + hd_w][water_px, 0] = 24
        base_arr[PAD : PAD + hd_h, PAD : PAD + hd_w][water_px, 1] = 112
        base_arr[PAD : PAD + hd_h, PAD : PAD + hd_w][water_px, 2] = 128
        base_arr[PAD : PAD + hd_h, PAD : PAD + hd_w][water_px, 3] = (water_alpha[water_px] * 255.0).astype(np.uint8)
        canvas = Image.fromarray(base_arr, mode="RGBA")
        d = ImageDraw.Draw(canvas)

        # Layer 1: Variable-density organic leaves & rounded shrub lobes
        step = 18
        for gy in range(0, hd_h + 1, step):
            for gx in range(0, hd_w + 1, step):
                sx = min(hd_w - 1, max(0, gx))
                sy = min(hd_h - 1, max(0, gy))
                if up_solid[sy, sx] < 0.40:
                    continue
                if up_water[sy, sx] > 0.55:
                    rx = PAD + gx + rng.randint(-6, 6)
                    ry = PAD + gy + rng.randint(-6, 6)
                    d.ellipse((rx - 14, ry - 9, rx + 14, ry + 9), fill=(28, 122, 138, 230), outline=(18, 82, 98, 200), width=2)
                    d.arc((rx - 10, ry - 4, rx + 10, ry + 4), 15, 165, fill=(138, 232, 238, 210), width=2)
                else:
                    # Low-frequency forest density: creates airy sparse pockets vs dense thickets
                    density = 0.55 + 0.40 * math.sin(gx * 0.026 + phase) * math.cos(gy * 0.028 - phase)
                    is_border = edge_dist[sy, sx] < 18.0
                    if not is_border and rng.random() > density:
                        # Sparse pocket: draw a subtle mossy patch or small twig instead of a dense leaf
                        if rng.random() < 0.35:
                            px, py = PAD + gx + rng.randint(-5, 5), PAD + gy + rng.randint(-5, 5)
                            d.ellipse((px - 8, py - 6, px + 8, py + 6), fill=(30, 68, 34, 180))
                        continue
                    lx = PAD + gx + rng.randint(-8, 8)
                    ly = PAD + gy + rng.randint(-8, 8)
                    fill, vein = rng.choice(leaf_palette)
                    draw_cartoon_leaf(
                        d,
                        lx,
                        ly,
                        length=rng.uniform(26.0, 42.0),
                        width=rng.uniform(11.0, 17.0),
                        angle=rng.uniform(0.0, 2.0 * math.pi),
                        fill=fill,
                        vein_col=vein,
                    )

        # Layer 2: Sunlit fern & palm frond accents
        for gy in range(10, hd_h, 28):
            for gx in range(10, hd_w, 28):
                if up_solid[gy, gx] < 0.5 or up_water[gy, gx] > 0.55:
                    continue
                if rng.random() < 0.55:
                    fill, vein = leaf_palette[rng.choice([2, 3])]
                    draw_cartoon_leaf(
                        d,
                        PAD + gx + rng.randint(-4, 4),
                        PAD + gy + rng.randint(-4, 4),
                        length=rng.uniform(20.0, 30.0),
                        width=rng.uniform(7.0, 11.0),
                        angle=rng.uniform(-0.8, 0.8) - math.pi * 0.5,
                        fill=fill,
                        vein_col=vein,
                    )

        # Layer 3: Cute cartoon tropical hibiscus & golden blooms
        ys, xs = np.where(flower_mask > 0)
        if len(xs) > 0:
            for _ in range(min(10, max(3, len(xs) // 20))):
                idx = rng.randrange(len(xs))
                fx = PAD + int(xs[idx] * SCALE)
                fy = PAD + int(ys[idx] * SCALE)
                kind = int(flower_mask[ys[idx], xs[idx]])
                bcol = (238, 72, 78, 255) if kind == 2 else ((218, 92, 224, 255) if kind == 3 else (248, 206, 56, 255))
                for p in range(5):
                    ang = (2.0 * math.pi * p) / 5.0
                    px = fx + math.cos(ang) * 7
                    py = fy + math.sin(ang) * 7
                    d.ellipse((px - 5, py - 5, px + 5, py + 5), fill=bcol, outline=INK, width=2)
                d.ellipse((fx - 4, fy - 4, fx + 4, fy + 4), fill=(252, 232, 92, 255), outline=INK, width=1)

        out_name = f"flora_{addr}"
        canvas.save(SPRITE_DIR / f"{out_name}.png", "PNG")
        generated.append(out_name)

    return generated


def make_normal_map(src_path: pathlib.Path, dst_path: pathlib.Path) -> None:
    img = Image.open(src_path).convert("RGBA")
    arr = np.asarray(img, dtype=np.float32) / 255.0
    alpha = arr[:, :, 3]
    luma = 0.299 * arr[:, :, 0] + 0.587 * arr[:, :, 1] + 0.114 * arr[:, :, 2]

    dist = distance_transform_edt(alpha > 0.15).astype(np.float32)
    height = np.clip(dist / 14.0, 0.0, 1.0) * 0.75 + luma * (alpha > 0.15) * 0.25
    height = gaussian_filter(height, sigma=1.2)

    gy, gx = np.gradient(height)
    strength = 3.0
    nx = -gx * strength
    ny = -gy * strength
    nz = np.ones_like(nx)
    norm = np.sqrt(nx * nx + ny * ny + nz * nz) + 1e-6

    out = np.zeros((arr.shape[0], arr.shape[1], 4), dtype=np.uint8)
    out[:, :, 0] = np.clip((nx / norm * 0.5 + 0.5) * 255.0, 0, 255).astype(np.uint8)
    out[:, :, 1] = np.clip((ny / norm * 0.5 + 0.5) * 255.0, 0, 255).astype(np.uint8)
    out[:, :, 2] = np.clip((nz / norm * 0.5 + 0.5) * 255.0, 0, 255).astype(np.uint8)
    out[:, :, 3] = (alpha * 255.0).astype(np.uint8)
    Image.fromarray(out, mode="RGBA").save(dst_path, "PNG")


def build_forest_floor() -> None:
    """Generate a subtle, organic cartoon mossy jungle floor texture (1440x1080)."""
    rng = random.Random(198405)
    w, h = 720, 540
    # Subtle earthy mossy base with soft dappled canopy variation
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    dapple = (
        0.5
        + 0.25 * np.sin(xx * 0.018 + 0.4) * np.cos(yy * 0.022)
        + 0.25 * np.sin((xx + yy) * 0.012)
    )
    arr = np.zeros((h, w, 4), dtype=np.uint8)
    arr[:, :, 0] = np.clip(22.0 + dapple * 10.0, 0, 255).astype(np.uint8)
    arr[:, :, 1] = np.clip(32.0 + dapple * 14.0, 0, 255).astype(np.uint8)
    arr[:, :, 2] = np.clip(20.0 + dapple * 8.0, 0, 255).astype(np.uint8)
    arr[:, :, 3] = 255
    floor = Image.fromarray(arr, mode="RGBA")
    d = ImageDraw.Draw(floor)

    # Subtle moss patches, tiny grass tufts, and fallen leaves (alpha-composited so floor stays opaque!)
    overlay = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(overlay)
    for _ in range(90):
        px = rng.randint(0, w - 1)
        py = rng.randint(0, h - 1)
        rx = rng.randint(18, 46)
        ry = rng.randint(12, 30)
        d.ellipse((px - rx, py - ry, px + rx, py + ry), fill=(32, 54, 28, 70))

    for _ in range(160):
        px = rng.randint(8, w - 8)
        py = rng.randint(8, h - 8)
        if rng.random() < 0.6:
            for dx in (-3, 0, 3):
                d.line((px, py, px + dx, py - rng.randint(4, 7)), fill=(52, 88, 42, 140), width=1)
        else:
            ang = rng.uniform(0, math.pi)
            lx = math.cos(ang) * 5
            ly = math.sin(ang) * 5
            d.ellipse((px - abs(lx) - 2, py - abs(ly) - 2, px + abs(lx) + 2, py + abs(ly) + 2), fill=(78, 64, 36, 120))

    floor = Image.alpha_composite(floor, overlay)

    floor = floor.resize((1440, 1080), Image.Resampling.BILINEAR)
    floor.save(SPRITE_DIR / "forest_floor.png", "PNG")


def build_botanical_decals() -> None:
    """Generate 6 transparent cartoon botanical accent decals to break up repeated hedge tiles."""
    # 0: Large Monstera cluster
    for idx in range(6):
        img = Image.new("RGBA", (96, 96), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        if idx == 0:
            for ang, col, vein in [(-0.4, (42, 142, 56, 255), (96, 198, 86, 255)), (0.5, (56, 166, 62, 255), (128, 218, 96, 255))]:
                draw_cartoon_leaf(d, 48 + math.cos(ang) * 10, 48 + math.sin(ang) * 10, 46, 18, ang, col, vein)
        elif idx == 1:
            # Sunlit golden-green fern fan
            for i in range(-2, 3):
                draw_cartoon_leaf(d, 48 + i * 7, 52, 38, 9, -math.pi * 0.5 + i * 0.28, (76, 178, 64, 255), (144, 224, 98, 255))
        elif idx == 2:
            # Tropical crimson hibiscus cluster
            for fx, fy in [(38, 44), (58, 52)]:
                for p in range(5):
                    a = (2.0 * math.pi * p) / 5.0
                    d.ellipse((fx + math.cos(a) * 9 - 6, fy + math.sin(a) * 9 - 6, fx + math.cos(a) * 9 + 6, fy + math.sin(a) * 9 + 6), fill=(238, 68, 76, 255), outline=INK, width=2)
                d.ellipse((fx - 5, fy - 5, fx + 5, fy + 5), fill=(252, 228, 78, 255), outline=INK, width=1)
        elif idx == 3:
            # Mossy jungle stone
            d.ellipse((20, 34, 76, 74), fill=(92, 104, 88, 255), outline=INK, width=3)
            d.ellipse((28, 36, 68, 56), fill=(62, 148, 64, 230))
        elif idx == 4:
            # Purple orchid / berry vine
            for fx, fy in [(34, 42), (50, 56), (64, 38)]:
                d.ellipse((fx - 8, fy - 8, fx + 8, fy + 8), fill=(196, 78, 212, 255), outline=INK, width=2)
                d.ellipse((fx - 3, fy - 3, fx + 3, fy + 3), fill=(252, 218, 92, 255))
        else:
            # Cute spotted toadstool pair
            for mx, my, s in [(36, 56, 1.0), (58, 62, 0.75)]:
                d.rectangle((mx - 5 * s, my - 4 * s, mx + 5 * s, my + 16 * s), fill=(242, 232, 208, 255), outline=INK, width=2)
                d.ellipse((mx - 14 * s, my - 18 * s, mx + 14 * s, my + 2 * s), fill=(226, 72, 58, 255), outline=INK, width=2)
                d.ellipse((mx - 6 * s, my - 12 * s, mx - 1 * s, my - 7 * s), fill=(252, 246, 232, 255))
        img.save(SPRITE_DIR / f"decal_{idx}.png", "PNG")


def main() -> int:
    flora_names = build_flora_tiles()
    build_forest_floor()
    build_botanical_decals()
    count = 0
    for png in sorted(SPRITE_DIR.glob("*.png")):
        if png.name.endswith("_n.png"):
            continue
        make_normal_map(png, SPRITE_DIR / f"{png.stem}_n.png")
        count += 1
    print(f"[OK] Built {len(flora_names)} organic cartoon flora tiles and {count} normal maps in {SPRITE_DIR}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
