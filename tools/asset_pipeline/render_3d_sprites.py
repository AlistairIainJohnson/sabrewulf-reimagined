#!/usr/bin/env python3
"""Headless Blender 3D-to-2D HD Sprite Renderer for Sabre Wulf Reimagined.

Models and renders Sabreman, Immortals (Wulf, Rhino, Hippo, Tribesman, Guardian, Fire),
5 distinct Orchid silhouettes, 4 Amulet quadrants, Treasures, Extra Life, and 14 Nasty species
using orthographic studio + rim lighting to transparent HD PNGs in assets/sprites/.

Usage:
    blender --background --python tools/asset_pipeline/render_3d_sprites.py
"""
import math
from pathlib import Path
import bpy

ROOT = Path(__file__).resolve().parent.parent.parent
OUT_DIR = ROOT / "assets" / "sprites"


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def setup_render(res_x: int, res_y: int, ortho_scale: float) -> bpy.types.Object:
    scene = bpy.context.scene
    for engine in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
        try:
            scene.render.engine = engine
            break
        except Exception:
            continue

    scene.render.resolution_x = res_x
    scene.render.resolution_y = res_y
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "Standard"

    def add_light(name: str, loc: tuple, rot: tuple, energy: float, color=(1, 1, 1)):
        ldata = bpy.data.lights.new(name=name, type="SUN")
        ldata.energy = energy
        ldata.color = color
        lobj = bpy.data.objects.new(name=name, object_data=ldata)
        lobj.location = loc
        lobj.rotation_euler = rot
        scene.collection.objects.link(lobj)

    add_light("KeyLight", (4, -6, 6), (math.radians(52), math.radians(-20), math.radians(28)), 4.0, (1.0, 0.96, 0.90))
    add_light("FillLight", (-5, -5, 2), (math.radians(70), math.radians(25), math.radians(-35)), 1.7, (0.45, 0.72, 0.95))
    add_light("RimLight", (0, 6, 4), (math.radians(120), 0, 0), 3.6, (0.90, 0.98, 0.85))

    cam_data = bpy.data.cameras.new("OrthoCam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = ortho_scale
    cam_obj = bpy.data.objects.new("OrthoCam", cam_data)
    cam_obj.location = (0.0, -8.0, 0.0)
    cam_obj.rotation_euler = (math.radians(90), 0.0, 0.0)
    scene.collection.objects.link(cam_obj)
    scene.camera = cam_obj
    return cam_obj


def make_mat(name: str, color: tuple, metallic: float = 0.15, roughness: float = 0.4, emission: tuple | None = None, emission_strength: float = 0.0) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if emission is not None and emission_strength > 0.0:
        bsdf.inputs["Emission Color"].default_value = (*emission, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def add_part(kind: str, loc: tuple, scale: tuple, rot: tuple, mat: bpy.types.Material) -> bpy.types.Object:
    if kind == "sphere":
        bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, location=loc)
    elif kind == "cyl":
        bpy.ops.mesh.primitive_cylinder_add(vertices=16, location=loc)
    elif kind == "cone":
        bpy.ops.mesh.primitive_cone_add(vertices=16, location=loc)
    elif kind == "torus":
        bpy.ops.mesh.primitive_torus_add(major_segments=24, minor_segments=10, location=loc)
    else:
        bpy.ops.mesh.primitive_cube_add(location=loc)
    obj = bpy.context.active_object
    obj.scale = scale
    obj.rotation_euler = rot
    obj.data.materials.append(mat)
    return obj


def render_to(filename: str) -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    bpy.context.scene.render.filepath = str(OUT_DIR / filename)
    bpy.ops.render.render(write_still=True)


def build_sabreman(pose: str) -> None:
    clear_scene()
    setup_render(128, 128, 2.4)
    khaki = make_mat("Khaki", (0.72, 0.58, 0.34), 0.05, 0.55)
    ivory = make_mat("Ivory", (0.94, 0.90, 0.78), 0.05, 0.35)
    skin = make_mat("Skin", (0.86, 0.64, 0.48), 0.0, 0.5)
    leather = make_mat("Leather", (0.32, 0.18, 0.09), 0.1, 0.45)
    steel = make_mat("Steel", (0.88, 0.92, 0.98), 0.92, 0.15)
    gold = make_mat("Gold", (0.96, 0.78, 0.22), 0.85, 0.2)

    z_off = -0.25 if pose == "sit" else 0.0
    # Torso
    add_part("cyl", (0, 0, 0.1 + z_off), (0.30, 0.22, 0.38), (0, 0, 0), khaki)
    # Belt & buckle
    add_part("cyl", (0, 0, -0.05 + z_off), (0.32, 0.24, 0.06), (0, 0, 0), leather)
    add_part("cube", (0.28, -0.05, -0.05 + z_off), (0.04, 0.08, 0.05), (0, 0, 0), gold)
    # Head + Pith Helmet
    add_part("sphere", (0, 0, 0.56 + z_off), (0.20, 0.20, 0.22), (0, 0, 0), skin)
    add_part("cyl", (0, 0, 0.68 + z_off), (0.34, 0.30, 0.05), (0, -0.1, 0), ivory)
    add_part("sphere", (0, 0, 0.76 + z_off), (0.24, 0.22, 0.18), (0, -0.1, 0), ivory)

    # Legs
    if pose == "walk1":
        add_part("cyl", (0.14, 0, -0.45), (0.11, 0.11, 0.32), (0, 0.45, 0), leather)
        add_part("cyl", (-0.14, 0, -0.45), (0.11, 0.11, 0.32), (0, -0.45, 0), leather)
    elif pose == "walk2":
        add_part("cyl", (0.04, 0, -0.45), (0.11, 0.11, 0.32), (0, -0.15, 0), leather)
        add_part("cyl", (-0.04, 0, -0.45), (0.11, 0.11, 0.32), (0, 0.15, 0), leather)
    elif pose == "sit":
        add_part("cyl", (0.22, 0, -0.48), (0.11, 0.11, 0.26), (0, 1.2, 0), leather)
        add_part("cyl", (0.16, 0.08, -0.48), (0.11, 0.11, 0.26), (0, 1.2, 0), leather)
    else:
        add_part("cyl", (0.12, 0, -0.45), (0.11, 0.11, 0.32), (0, 0.25, 0), leather)
        add_part("cyl", (-0.12, 0, -0.45), (0.11, 0.11, 0.32), (0, -0.25, 0), leather)

    # Sabre arm + steel blade
    if pose == "attack":
        add_part("cyl", (0.42, -0.05, 0.15), (0.09, 0.09, 0.28), (0, 1.57, 0), khaki)
        add_part("cube", (0.85, -0.05, 0.16), (0.42, 0.03, 0.06), (0, 0, 0), steel)
        smear = make_mat("Smear", (0.75, 0.92, 1.0), 0.2, 0.1, (0.65, 0.90, 1.0), 1.8)
        add_part("torus", (0.55, -0.06, 0.16), (0.55, 0.25, 0.04), (1.57, 0, 0), smear)
    else:
        add_part("cyl", (0.25, -0.05, 0.12 + z_off), (0.09, 0.09, 0.22), (0, 0.6, 0), khaki)
        add_part("cube", (0.44, -0.06, 0.22 + z_off), (0.04, 0.03, 0.36), (0, 0.4, 0), steel)

    render_to(f"sabreman_{pose}.png")


def build_beast(name: str, body_col: tuple, accent_col: tuple, res: int = 128) -> None:
    clear_scene()
    setup_render(res, res, 2.5)
    body = make_mat("Body", body_col, 0.1, 0.5)
    acc = make_mat("Acc", accent_col, 0.2, 0.3)
    eye = make_mat("Eye", (1.0, 0.15, 0.1), 0.0, 0.2, (1.0, 0.15, 0.1), 2.5)

    if name == "wulf":
        add_part("sphere", (0.0, 0, 0.05), (0.65, 0.28, 0.34), (0, 0, 0), body)
        add_part("sphere", (0.55, 0, 0.28), (0.32, 0.24, 0.26), (0, 0.1, 0), body)
        add_part("cone", (0.45, -0.1, 0.56), (0.10, 0.10, 0.18), (0, 0, 0), acc)
        add_part("cone", (0.82, 0, 0.24), (0.14, 0.12, 0.24), (0, 1.57, 0), body)
        add_part("sphere", (0.68, -0.15, 0.34), (0.06, 0.06, 0.06), (0, 0, 0), eye)
        add_part("cyl", (0.35, 0, -0.35), (0.10, 0.10, 0.28), (0, 0.3, 0), body)
        add_part("cyl", (-0.35, 0, -0.35), (0.10, 0.10, 0.28), (0, -0.3, 0), body)
    elif name == "rhino":
        add_part("sphere", (-0.05, 0, 0.05), (0.68, 0.34, 0.42), (0, 0, 0), body)
        add_part("sphere", (0.56, 0, 0.05), (0.28, 0.24, 0.26), (0, 0.2, 0), body)
        add_part("cone", (0.78, 0, 0.32), (0.10, 0.10, 0.28), (0, 0.3, 0), acc)
        add_part("cyl", (0.35, 0, -0.38), (0.14, 0.14, 0.24), (0, 0, 0), body)
        add_part("cyl", (-0.38, 0, -0.38), (0.14, 0.14, 0.24), (0, 0, 0), body)
    elif name == "hippo":
        add_part("sphere", (0, 0, 0.0), (0.72, 0.42, 0.44), (0, 0, 0), body)
        add_part("sphere", (0.58, 0, 0.08), (0.32, 0.30, 0.28), (0, 0, 0), body)
        add_part("cyl", (0.34, 0, -0.38), (0.15, 0.15, 0.20), (0, 0, 0), body)
        add_part("cyl", (-0.34, 0, -0.38), (0.15, 0.15, 0.20), (0, 0, 0), body)
    elif name == "tribesman":
        add_part("cyl", (0, 0, 0.05), (0.26, 0.22, 0.38), (0, 0, 0), body)
        add_part("sphere", (0, 0, 0.52), (0.22, 0.22, 0.24), (0, 0, 0), acc)
        add_part("cone", (0, 0, 0.82), (0.12, 0.12, 0.24), (0, 0, 0), eye)
        add_part("cyl", (0.36, -0.05, 0.15), (0.04, 0.04, 0.72), (0, 0.2, 0), acc)
        add_part("cyl", (0.12, 0, -0.42), (0.10, 0.10, 0.30), (0, 0.3, 0), body)
        add_part("cyl", (-0.12, 0, -0.42), (0.10, 0.10, 0.30), (0, -0.3, 0), body)
    elif name == "guardian":
        add_part("cyl", (0, 0, 0.0), (0.48, 0.38, 0.65), (0, 0, 0), body)
        add_part("sphere", (0, 0, 0.68), (0.32, 0.30, 0.34), (0, 0, 0), acc)
        add_part("sphere", (-0.12, -0.25, 0.72), (0.07, 0.07, 0.07), (0, 0, 0), eye)
        add_part("sphere", (0.12, -0.25, 0.72), (0.07, 0.07, 0.07), (0, 0, 0), eye)
    elif name == "fire":
        core = make_mat("FireCore", (1.0, 0.92, 0.55), 0.0, 0.2, (1.0, 0.85, 0.3), 3.0)
        tip = make_mat("FireTip", (1.0, 0.28, 0.08), 0.0, 0.3, (1.0, 0.28, 0.08), 2.0)
        add_part("sphere", (0, 0, -0.15), (0.42, 0.36, 0.45), (0, 0, 0), core)
        add_part("cone", (0, 0, 0.35), (0.34, 0.30, 0.55), (0, 0, 0), tip)
        add_part("cone", (0.22, 0, 0.15), (0.20, 0.20, 0.38), (0, 0.35, 0), tip)
        add_part("cone", (-0.22, 0, 0.18), (0.20, 0.20, 0.38), (0, -0.35, 0), tip)

    render_to(f"{name}.png")


def build_orchid(variant: str, col: tuple) -> None:
    clear_scene()
    setup_render(96, 96, 2.2)
    petal = make_mat("Petal", col, 0.1, 0.25, col, 1.4)
    stem = make_mat("Stem", (0.12, 0.55, 0.22), 0.0, 0.5)
    add_part("cyl", (0, 0, -0.45), (0.08, 0.08, 0.42), (0, 0, 0), stem)

    petals = 6 if variant == "white" else (4 if variant == "cyan" else (5 if variant == "red" else (7 if variant == "purple" else 8)))
    for i in range(petals):
        ang = (2.0 * math.pi * i) / petals
        px = math.cos(ang) * 0.42
        pz = math.sin(ang) * 0.42 + 0.15
        add_part("sphere", (px, 0, pz), (0.26, 0.12, 0.16), (0, -ang, 0), petal)
    core_col = (1.0, 0.95, 0.5) if variant != "yellow" else (1.0, 0.45, 0.1)
    core = make_mat("Core", core_col, 0.2, 0.2, core_col, 2.0)
    add_part("sphere", (0, -0.05, 0.15), (0.22, 0.16, 0.22), (0, 0, 0), core)
    render_to(f"orchid_{variant}.png")


def build_amulet(idx: int) -> None:
    clear_scene()
    setup_render(96, 96, 2.0)
    gold = make_mat("Gold", (0.98, 0.80, 0.22), 0.9, 0.18, (0.98, 0.78, 0.15), 0.8)
    gem = make_mat("Gem", (0.15, 0.88, 0.92), 0.1, 0.1, (0.15, 0.88, 0.92), 1.6)
    ang = idx * 0.5 * math.pi
    add_part("torus", (0, 0, 0), (0.48, 0.48, 0.18), (1.57, ang, 0), gold)
    add_part("sphere", (math.cos(ang) * 0.22, -0.08, math.sin(ang) * 0.22), (0.20, 0.14, 0.20), (0, 0, 0), gem)
    render_to(f"amulet_{idx}.png")


def build_pickup(name: str, col: tuple, emit: bool = False) -> None:
    clear_scene()
    setup_render(96, 96, 2.0)
    mat = make_mat("PMat", col, 0.65, 0.25, col if emit else None, 1.2 if emit else 0.0)
    if name == "extra_life":
        add_part("cyl", (0, 0, -0.1), (0.32, 0.26, 0.45), (0, 0, 0), mat)
        add_part("sphere", (0, 0, 0.45), (0.26, 0.26, 0.28), (0, 0, 0), mat)
    else:
        add_part("cube", (0, 0, 0), (0.45, 0.35, 0.38), (0.2, 0.3, 0.2), mat)
    render_to(f"{name}.png")


def build_nasty(species_id: int) -> None:
    clear_scene()
    setup_render(96, 96, 2.2)
    palettes = [
        (0.15, 0.15, 0.18), (0.85, 0.22, 0.18), (0.35, 0.25, 0.55), (0.18, 0.82, 0.32),
        (0.65, 0.42, 0.20), (0.25, 0.78, 0.45), (0.15, 0.72, 0.28), (0.55, 0.48, 0.42),
        (0.92, 0.75, 0.20), (0.32, 0.85, 0.25), (0.45, 0.55, 0.65), (0.20, 0.20, 0.25),
        (0.75, 0.30, 0.20), (0.62, 0.42, 0.15),
    ]
    col = palettes[species_id % len(palettes)]
    body = make_mat("NBody", col, 0.25, 0.35)
    eye = make_mat("NEye", (1.0, 0.9, 0.2), 0.0, 0.2, (1.0, 0.85, 0.2), 1.8)
    add_part("sphere", (0, 0, 0), (0.46, 0.32, 0.36), (0, 0, 0), body)
    add_part("sphere", (0.32, -0.15, 0.12), (0.10, 0.10, 0.10), (0, 0, 0), eye)
    if species_id in (2, 3, 8, 10): # winged species
        wing = make_mat("Wing", (0.82, 0.92, 1.0), 0.1, 0.2)
        add_part("cube", (-0.1, 0, 0.38), (0.42, 0.06, 0.22), (0, 0.35, 0), wing)
    else: # legged/crawling
        add_part("cyl", (0.25, 0, -0.35), (0.08, 0.08, 0.22), (0, 0.4, 0), body)
        add_part("cyl", (-0.25, 0, -0.35), (0.08, 0.08, 0.22), (0, -0.4, 0), body)
    render_to(f"nasty_{species_id}.png")


def main() -> None:
    for pose in ("walk1", "walk2", "attack", "sit"):
        build_sabreman(pose)
    build_beast("wulf", (0.12, 0.08, 0.22), (0.78, 0.82, 0.90))
    build_beast("rhino", (0.28, 0.32, 0.36), (0.88, 0.86, 0.78))
    build_beast("hippo", (0.30, 0.40, 0.52), (0.85, 0.82, 0.78))
    build_beast("tribesman", (0.68, 0.36, 0.18), (0.92, 0.76, 0.30))
    build_beast("guardian", (0.26, 0.48, 0.34), (0.45, 0.52, 0.48))
    build_beast("fire", (1.0, 0.5, 0.1), (1.0, 0.9, 0.4))

    for var, col in [
        ("white", (0.95, 0.94, 0.88)),
        ("cyan", (0.15, 0.88, 0.98)),
        ("red", (0.95, 0.18, 0.22)),
        ("purple", (0.82, 0.25, 0.95)),
        ("yellow", (0.98, 0.84, 0.15)),
    ]:
        build_orchid(var, col)

    for i in range(4):
        build_amulet(i)
    build_pickup("treasure", (0.95, 0.75, 0.20), False)
    build_pickup("extra_life", (0.88, 0.18, 0.22), True)
    for sp in range(14):
        build_nasty(sp)


if __name__ == "__main__":
    main()
