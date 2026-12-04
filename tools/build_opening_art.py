"""Generate cohesive, palette-locked pixel-art assets for the Phase VI Opening Benchmark.

Rebuilds:
- Aster player sheets (`48x56` frames, crimson scarf/cape, cyan core pauldron, articulated motion)
- Refined organic beasts (`forager.png`, `enemy_e01_forager.png`, `enemy_e03_skitter.png`, `enemy_v02_forager.png`)
- Grounded architectural buildings & hero landmarks (`opening_guild_hall.png`, `opening_orphanage.png`,
  `opening_workshop.png`, `opening_aether_tree.png`, `opening_release_fountain.png`,
  `opening_arch_bridge.png`, `opening_skyhunt_tower.png`, `opening_warp_ring.png`)
- Parallax/foreground framing (`opening_far_aqueduct.png`, `opening_foreground_leaves.png`)
- Bridges, gates, lanterns, pickups, wildlife, and radial glow sprite

Run: python tools/build_opening_art.py
"""
from pathlib import Path
from PIL import Image, ImageDraw
import math
import random

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "art/runtime"
PRE = ROOT / "art/previews"
OUT.mkdir(parents=True, exist_ok=True)
PRE.mkdir(parents=True, exist_ok=True)

P = {
    "ink": "#141c28",
    "shadow": "#202c3f",
    "slate": "#3a4d62",
    "stone": "#647687",
    "stone_hi": "#93a3ab",
    "stone_top": "#c7cbc4",
    "cream": "#e8dfc8",
    "warm_wall": "#b89f85",
    "warm_dark": "#786250",
    "wood_dk": "#3d2922",
    "wood": "#664332",
    "wood_lt": "#936345",
    "wood_hi": "#bd885c",
    "roof_dk": "#5c272c",
    "roof": "#8f3b3b",
    "roof_hi": "#bd564b",
    "red_dk": "#6e222e",
    "red": "#b53642",
    "red_hi": "#e0565c",
    "skin_sh": "#ba7f5c",
    "skin": "#dfaa82",
    "skin_hi": "#f4cba6",
    "hair_dk": "#2c1e1d",
    "hair": "#4f362f",
    "hair_hi": "#755244",
    "silver_dk": "#586878",
    "silver": "#9db0b8",
    "silver_hi": "#dbe6e4",
    "bronze_dk": "#593e24",
    "bronze": "#92683b",
    "gold": "#cf9d4c",
    "gold_hi": "#f0c975",
    "amber": "#f59d3d",
    "glow_warm": "#ffdf8c",
    "leaf_dk": "#1d382c",
    "leaf": "#366341",
    "leaf_md": "#588c49",
    "leaf_hi": "#8bbd56",
    "vine": "#6d4d8f",
    "blossom": "#c97be0",
    "blossom_hi": "#f0b5ff",
    "water_dk": "#1d425c",
    "water": "#336d8a",
    "water_lt": "#5cb2bd",
    "cyan_dk": "#236c7a",
    "cyan": "#47c7c4",
    "cyan_hi": "#a6f7eb",
    "violet_dk": "#362054",
    "violet": "#7342b8",
    "violet_hi": "#c57cff",
    "far_sky": "#6d88a8",
    "far_mist": "#8da9c4",
}


def hx(key: str, alpha: int = 255) -> tuple[int, int, int, int]:
    s = P[key].lstrip("#")
    return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16), alpha)


def new_canvas(w: int, h: int) -> tuple[Image.Image, ImageDraw.ImageDraw]:
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def outlined_ellipse(d: ImageDraw.ImageDraw, xy, fill, outline="ink") -> None:
    x0, y0, x1, y1 = xy
    d.ellipse((x0 - 1, y0 - 1, x1 + 1, y1 + 1), fill=hx(outline))
    d.ellipse((x0, y0, x1, y1), fill=hx(fill))


def draw_aster_frame(action: str, f: int, total: int) -> Image.Image:
    im, d = new_canvas(48, 56)
    phase = f / max(1, total)
    bob = 0
    lean = 0
    cape_wave = int(round(math.sin(phase * math.tau) * 2))
    leg_l = 0
    leg_r = 0
    crouch = 0
    knees_tuck = 0
    air_spread = 0
    wall_pose = False
    is_hurt_flash = (action == "hurt" and f == 0)

    if action == "idle":
        bob = 1 if f in (1, 2) else 0
    elif action == "run":
        stride = math.sin(phase * math.tau)
        bob = -1 if abs(stride) > 0.6 else 0
        lean = 2
        leg_l = int(round(stride * 6))
        leg_r = -leg_l
        cape_wave = -3 + (f % 3)
    elif action == "turn":
        crouch = 2
        lean = -2 if f == 0 else 2
        leg_l = 3 if f == 0 else -2
        leg_r = -3 if f == 0 else 2
        cape_wave = 5 if f == 0 else -4
    elif action == "jump":
        if f == 0:
            crouch = 2
            lean = 1
            cape_wave = 3
        elif f == 1:
            bob = -3
            lean = 2
            leg_l = -4
            leg_r = 3
            knees_tuck = 4
            cape_wave = 5
        else:
            bob = -2
            lean = 1
            leg_l = -3
            leg_r = 2
            knees_tuck = 3
            cape_wave = 4
    elif action == "fall":
        bob = -1 if f % 2 == 0 else 0
        lean = -1
        air_spread = 3
        leg_l = -4
        leg_r = 4
        cape_wave = -6 - (f % 2) * 2
    elif action == "double_jump":
        bob = -4 if f < 2 else -2
        lean = 2
        knees_tuck = 5
        leg_l = -3
        leg_r = 4
        cape_wave = 5
    elif action == "land":
        crouch = 4 if f < 2 else 1
        lean = 2 if f < 2 else 0
        air_spread = 3 if f < 2 else 1
        leg_l = -3
        leg_r = 3
        cape_wave = -2
    elif action == "wall_slide":
        wall_pose = True
        bob = f % 2
        lean = -2
        leg_l = -2
        leg_r = 3
        knees_tuck = 2
        cape_wave = -6
    elif action == "wall_jump":
        bob = -3
        lean = 3
        leg_l = -5
        leg_r = 5
        knees_tuck = 3
        cape_wave = -5
    elif action == "dodge":
        crouch = 6
        lean = 5
        leg_l = -7
        leg_r = 6
        cape_wave = -7
    elif action in ("blade", "blade_up", "blade_down"):
        lean = 3 if f in (2, 3) else (-2 if f == 0 else 1)
        bob = 1 if f in (2, 3) else 0
        leg_l = 3 if f in (2, 3) else -2
        leg_r = -3 if f in (2, 3) else 2
        cape_wave = -4 if f in (2, 3) else 2
    elif action == "pogo":
        bob = -4 if f < 2 else -2
        lean = 1
        knees_tuck = 5
        leg_l = -2
        leg_r = 2
        cape_wave = 4
    elif action in ("fire", "fire_up", "fire_down"):
        lean = -2 if f in (0, 1) else 0
        bob = 1 if f == 0 else 0
        cape_wave = -2
    elif action == "hurt":
        lean = -4 if f < 2 else -2
        bob = -1 if f == 0 else 2
        crouch = 1 if f > 0 else 0
        leg_l = -3
        leg_r = 2
        cape_wave = 5
    elif action == "heal":
        crouch = 3 if f in (1, 2) else 2
        lean = 0
        cape_wave = -1 + (f % 2)
    elif action == "echo_release":
        bob = -1 if f in (1, 2) else 0
        lean = 1
        cape_wave = -3
    elif action == "rewind":
        lean = -3
        bob = -1 if f % 2 == 0 else 1
        leg_l = -3
        leg_r = 2
        cape_wave = 6
    elif action == "defeat":
        crouch = 3 + f * 3
        lean = -2 - f
        leg_l = -4
        leg_r = 4
        cape_wave = 3

    cx = 21 + lean
    top_y = bob + crouch
    gy = 51 - (knees_tuck // 2)

    # Jet/Echo aura behind backpack for double_jump, dodge, heal, rewind, echo_release
    if action in ("double_jump", "dodge", "pogo") and f < 3:
        fx_x = cx - 10
        fx_y = 33 + top_y
        d.polygon([(fx_x, fx_y - 3), (fx_x - 8 - f, fx_y), (fx_x, fx_y + 4)], fill=hx("cyan"))
        d.polygon([(fx_x, fx_y - 1), (fx_x - 5, fx_y + 1), (fx_x, fx_y + 2)], fill=hx("cyan_hi"))
    if action in ("heal", "echo_release", "rewind"):
        ring_r = 12 + (f % 3) * 2
        ring_col = "violet_hi" if action == "rewind" else "cyan_hi"
        d.arc((cx - ring_r, 24 + top_y - ring_r, cx + ring_r, 24 + top_y + ring_r), start=15, end=165, fill=hx(ring_col))
        d.arc((cx - ring_r, 20 + top_y - ring_r, cx + ring_r, 20 + top_y + ring_r), start=195, end=345, fill=hx("cyan"))

    # Trailing crimson scarf/cape behind back
    cape_pts = [
        (cx - 5, 22 + top_y),
        (cx - 13 - max(0, lean), 28 + top_y + cape_wave // 2),
        (cx - 17 - lean, 38 + top_y + cape_wave),
        (cx - 12 - lean, 42 + top_y + cape_wave),
        (cx - 7, 36 + top_y + cape_wave // 2),
        (cx - 2, 32 + top_y),
    ]
    d.polygon(cape_pts, fill=hx("red_dk"), outline=hx("ink"))
    d.polygon([
        (cx - 5, 23 + top_y),
        (cx - 12 - max(0, lean), 28 + top_y + cape_wave // 2),
        (cx - 14 - lean, 37 + top_y + cape_wave),
        (cx - 6, 33 + top_y),
    ], fill=hx("red"))
    d.line([(cx - 5, 23 + top_y), (cx - 11 - lean, 28 + top_y + cape_wave // 2)], fill=hx("red_hi"))

    # Brass Aether backpack
    d.rectangle((cx - 10, 21 + top_y, cx - 3, 35 + top_y), fill=hx("bronze_dk"), outline=hx("ink"))
    d.rectangle((cx - 9, 22 + top_y, cx - 4, 34 + top_y), fill=hx("bronze"))
    d.rectangle((cx - 8, 24 + top_y, cx - 5, 28 + top_y), fill=hx("cyan_hi" if action in ("heal", "rewind", "double_jump") else "cyan"))
    d.rectangle((cx - 8, 30 + top_y, cx - 5, 32 + top_y), fill=hx("gold_hi"))

    # Far leg
    knee_bend_r = knees_tuck + crouch // 2
    d.polygon([
        (cx - 3, 34 + top_y), (cx + 2, 34 + top_y),
        (cx + 1 + leg_r + air_spread, gy - 3 - knee_bend_r // 2),
        (cx + 4 + leg_r + air_spread, gy),
        (cx - 3 + leg_r + air_spread, gy),
        (cx - 4 + leg_r, gy - 4),
    ], fill=hx("shadow"), outline=hx("ink"))
    d.rectangle((cx - 3 + leg_r + air_spread, gy - 4, cx + 3 + leg_r + air_spread, gy - 1), fill=hx("wood_dk"))

    # Near leg
    d.polygon([
        (cx - 2, 34 + top_y), (cx + 4, 34 + top_y),
        (cx + 3 + leg_l - air_spread, gy - 3 - knee_bend_r),
        (cx + 6 + leg_l - air_spread, gy),
        (cx - 2 + leg_l - air_spread, gy),
        (cx - 3 + leg_l, gy - 4),
    ], fill=hx("slate"), outline=hx("ink"))
    d.rectangle((cx - 1 + leg_l - air_spread, gy - 7, cx + 3 + leg_l - air_spread, gy - 4), fill=hx("silver"))
    d.rectangle((cx - 1 + leg_l - air_spread, gy - 4, cx + 5 + leg_l - air_spread, gy - 1), fill=hx("wood"))
    d.line([(cx - 1 + leg_l - air_spread, gy), (cx + 5 + leg_l - air_spread, gy)], fill=hx("silver_dk"))

    # Torso armored coat & leather belt
    torso_fill = "cream" if is_hurt_flash else "wood_dk"
    d.polygon([
        (cx - 5, 20 + top_y), (cx + 5, 20 + top_y),
        (cx + 6, 36 + top_y), (cx - 5, 36 + top_y),
    ], fill=hx(torso_fill), outline=hx("ink"))
    d.rectangle((cx - 3, 21 + top_y, cx + 4, 34 + top_y), fill=hx("silver_dk"))
    d.rectangle((cx - 2, 22 + top_y, cx + 3, 29 + top_y), fill=hx("silver"))
    d.line([(cx - 3, 22 + top_y), (cx + 4, 29 + top_y)], fill=hx("bronze"))
    d.line([(cx + 3, 22 + top_y), (cx - 3, 29 + top_y)], fill=hx("wood"))
    d.rectangle((cx - 4, 33 + top_y, cx + 5, 35 + top_y), fill=hx("bronze"))
    d.rectangle((cx, 33 + top_y, cx + 2, 35 + top_y), fill=hx("gold_hi"))

    # Flowing red neck scarf collar
    d.polygon([
        (cx - 6, 19 + top_y), (cx + 6, 19 + top_y),
        (cx + 5, 24 + top_y), (cx - 5, 24 + top_y),
    ], fill=hx("red"), outline=hx("ink"))
    d.line([(cx - 4, 20 + top_y), (cx + 4, 20 + top_y)], fill=hx("red_hi"))

    # Head & expressive windswept brown hair
    d.polygon([
        (cx - 4, 11 + top_y), (cx + 5, 11 + top_y),
        (cx + 6, 18 + top_y), (cx + 1, 20 + top_y), (cx - 4, 18 + top_y),
    ], fill=hx("skin"), outline=hx("ink"))
    d.rectangle((cx + 2, 13 + top_y, cx + 5, 17 + top_y), fill=hx("skin_hi"))
    eye_y = 13 + top_y if action in ("fire_up", "blade_up", "jump") else (15 + top_y if action in ("fire_down", "blade_down", "fall") else 14 + top_y)
    d.rectangle((cx + 3, eye_y, cx + 4, eye_y + 1), fill=hx("ink"))
    d.polygon([
        (cx - 7, 14 + top_y), (cx - 8, 10 + top_y), (cx - 5, 8 + top_y),
        (cx - 4, 5 + top_y), (cx + 1, 7 + top_y), (cx + 4, 5 + top_y),
        (cx + 7, 9 + top_y), (cx + 8, 12 + top_y), (cx + 3, 12 + top_y),
        (cx - 1, 14 + top_y), (cx - 4, 17 + top_y),
    ], fill=hx("hair"), outline=hx("ink"))
    d.line([(cx - 4, 9 + top_y), (cx + 3, 9 + top_y)], fill=hx("hair_hi"))

    # Shoulder silver pauldron + glowing cyan core
    d.polygon([
        (cx - 4, 20 + top_y), (cx + 2, 20 + top_y),
        (cx + 3, 25 + top_y), (cx - 4, 25 + top_y),
    ], fill=hx("silver"), outline=hx("ink"))
    d.rectangle((cx - 2, 21 + top_y, cx, 23 + top_y), fill=hx("cyan_hi" if action in ("heal", "echo_release") else "cyan"))
    d.point((cx - 1, 22 + top_y), fill=hx("cyan_hi"))

    # Near arm + pose-accurate weapon / hand
    if action in ("blade", "blade_up", "blade_down", "pogo"):
        if action == "blade":
            angles = [-1.4, -0.7, 0.05, 0.35, 0.15, -0.4]
        elif action == "blade_up":
            angles = [-2.5, -2.0, -1.55, -1.25, -1.4, -1.7]
        else:
            angles = [0.6, 1.15, 1.55, 1.85, 1.5, 1.2]
        ang = angles[f % len(angles)]
        ax0, ay0 = cx + 1, 25 + top_y
        hx1 = int(round(ax0 + math.cos(ang) * 7))
        hy1 = int(round(ay0 + math.sin(ang) * 7))
        d.line([(ax0, ay0), (hx1, hy1)], fill=hx("ink"), width=4)
        d.line([(ax0, ay0), (hx1, hy1)], fill=hx("silver"), width=2)
        bx1 = int(round(hx1 + math.cos(ang) * 15))
        by1 = int(round(hy1 + math.sin(ang) * 15))
        d.line([(hx1, hy1), (bx1, by1)], fill=hx("ink"), width=4)
        d.line([(hx1, hy1), (bx1, by1)], fill=hx("cyan_hi" if f in (2, 3) else "silver_hi"), width=2)
    elif action == "fire_up":
        recoil = 2 if f in (0, 1) else 0
        d.rectangle((cx, 17 + top_y + recoil, cx + 4, 26 + top_y), fill=hx("wood_dk"), outline=hx("ink"))
        d.rectangle((cx + 1, 7 + top_y + recoil, cx + 4, 19 + top_y + recoil), fill=hx("ink"))
        d.rectangle((cx + 2, 8 + top_y + recoil, cx + 3, 18 + top_y + recoil), fill=hx("silver"))
        d.point((cx + 2, 11 + top_y + recoil), fill=hx("cyan_hi"))
        if f in (0, 1):
            d.ellipse((cx, 1 + top_y, cx + 5, 7 + top_y), fill=hx("cyan_hi"))
    elif action == "fire_down":
        recoil = -2 if f in (0, 1) else 0
        d.rectangle((cx, 25 + top_y + recoil, cx + 4, 32 + top_y), fill=hx("wood_dk"), outline=hx("ink"))
        d.rectangle((cx + 1, 30 + top_y + recoil, cx + 4, 42 + top_y + recoil), fill=hx("ink"))
        d.rectangle((cx + 2, 31 + top_y + recoil, cx + 3, 41 + top_y + recoil), fill=hx("silver"))
        d.point((cx + 2, 38 + top_y + recoil), fill=hx("cyan_hi"))
        if f in (0, 1):
            d.ellipse((cx, 41 + top_y, cx + 5, 47 + top_y), fill=hx("cyan_hi"))
    elif wall_pose:
        d.line([(cx + 1, 25 + top_y), (cx - 5, 22 + top_y)], fill=hx("ink"), width=4)
        d.line([(cx + 1, 25 + top_y), (cx - 5, 22 + top_y)], fill=hx("silver"), width=2)
    elif action in ("heal", "echo_release"):
        if action == "heal":
            d.rectangle((cx - 1, 24 + top_y, cx + 4, 28 + top_y), fill=hx("silver"), outline=hx("ink"))
            d.ellipse((cx + 1, 22 + top_y, cx + 6, 27 + top_y), fill=hx("cyan_hi"))
        else:
            d.line([(cx + 1, 25 + top_y), (cx + 8, 15 + top_y)], fill=hx("ink"), width=4)
            d.line([(cx + 1, 25 + top_y), (cx + 8, 15 + top_y)], fill=hx("silver"), width=2)
            d.ellipse((cx + 6, 10 + top_y, cx + 13, 17 + top_y), fill=hx("cyan_hi"))
    elif action == "hurt":
        d.line([(cx + 1, 25 + top_y), (cx + 5, 19 + top_y)], fill=hx("ink"), width=4)
        d.line([(cx + 1, 25 + top_y), (cx + 5, 19 + top_y)], fill=hx("silver"), width=2)
    else:
        recoil = -2 if (action == "fire" and f in (0, 1)) else 0
        d.rectangle((cx - 1, 25 + top_y, cx + 6 + recoil, 29 + top_y), fill=hx("wood_dk"), outline=hx("ink"))
        d.rectangle((cx + 3 + recoil, 26 + top_y, cx + 6 + recoil, 28 + top_y), fill=hx("silver"))
        d.point((cx + 4 + recoil, 27 + top_y), fill=hx("cyan"))
        # Pulse Carbine / Aether Rifle
        gx0 = cx + 5 + recoil
        d.rectangle((gx0, 24 + top_y, gx0 + 13, 28 + top_y), fill=hx("ink"))
        d.rectangle((gx0 + 1, 25 + top_y, gx0 + 12, 26 + top_y), fill=hx("silver"))
        d.rectangle((gx0 + 1, 27 + top_y, gx0 + 6, 28 + top_y), fill=hx("wood_lt"))
        d.rectangle((gx0 + 7, 25 + top_y, gx0 + 10, 26 + top_y), fill=hx("cyan_hi"))
        if action == "fire" and f in (0, 1):
            d.ellipse((gx0 + 13, 23 + top_y, gx0 + 18, 28 + top_y), fill=hx("cyan_hi"))
    return im


def build_aster_sheets() -> None:
    specs = [
        ("idle", 4),
        ("run", 8),
        ("turn", 2),
        ("jump", 4),
        ("fall", 4),
        ("double_jump", 4),
        ("land", 3),
        ("wall_slide", 3),
        ("wall_jump", 3),
        ("dodge", 4),
        ("blade", 6),
        ("blade_up", 6),
        ("blade_down", 6),
        ("pogo", 4),
        ("fire", 4),
        ("fire_up", 4),
        ("fire_down", 4),
        ("hurt", 3),
        ("heal", 4),
        ("echo_release", 4),
        ("rewind", 4),
        ("defeat", 3),
    ]
    sheet_preview = Image.new("RGBA", (420, 1320), (22, 32, 46, 255))
    py = 8
    for action, count in specs:
        sheet = Image.new("RGBA", (48 * count, 56), (0, 0, 0, 0))
        for f in range(count):
            sheet.paste(draw_aster_frame(action, f, count), (48 * f, 0))
        sheet.save(OUT / f"aster_{action}.png")
        if py + 56 <= sheet_preview.height:
            sheet_preview.alpha_composite(sheet, (8, py))
            py += 58
    sheet_preview.save(PRE / "aster_animations_contact.png")


def draw_forager_48x32(f: int) -> Image.Image:
    im, d = new_canvas(48, 32)
    bob = 1 if f in (1, 2) else 0
    s = [-3, -1, 1, 3, 1, -1][f % 6]
    for lx in (11 + s, 18 - s, 28 + s, 34 - s):
        d.line([(lx, 21 + bob), (lx + (s // 2), 29)], fill=hx("ink"), width=4)
        d.line([(lx, 21 + bob), (lx + (s // 2), 29)], fill=hx("wood_dk"), width=2)
    outlined_ellipse(d, (8, 10 + bob, 37, 25 + bob), "wood_lt")
    d.ellipse((11, 11 + bob, 34, 21 + bob), fill=hx("bronze"))
    d.ellipse((14, 12 + bob, 30, 17 + bob), fill=hx("gold"))
    # Mossy bristle ridges along carapace
    for sx in (13, 19, 25):
        d.polygon([(sx, 11 + bob), (sx + 3, 5 + bob), (sx + 6, 11 + bob)], fill=hx("leaf_hi"), outline=hx("ink"))
    # Head snout + cyan optic
    d.polygon([(31, 12 + bob), (41, 15 + bob), (39, 21 + bob), (30, 21 + bob)], fill=hx("cream"), outline=hx("ink"))
    d.rectangle((35, 16 + bob, 37, 18 + bob), fill=hx("cyan"))
    return im


def draw_enemy_48x48_variant(kind: str, f: int) -> Image.Image:
    im, d = new_canvas(48, 48)
    phase = (
        "idle" if f < 2 else
        "move" if f < 5 else
        "tell" if f < 7 else
        "attack" if f < 9 else
        "recover" if f < 11 else
        "hurt"
    )
    sub = f if f < 2 else (f - 2 if f < 5 else (f - 5 if f < 7 else (f - 7 if f < 9 else (f - 9 if f < 11 else 0))))
    bob = 1 if (phase == "idle" and sub == 1) else (-2 if phase == "attack" else (1 if phase == "tell" else 0))
    stride = (-3, 0, 3)[sub] if phase == "move" else (4 if phase == "attack" else (-2 if phase == "tell" else 0))

    if kind == "skitter":
        shell = "cream" if phase == "hurt" else ("violet" if phase != "attack" else "red")
        trim = "violet_hi" if phase != "tell" else "amber"
        for i, lx in enumerate((11, 18, 28, 35)):
            foot_x = lx + (stride if i % 2 == 0 else -stride)
            knee_x = lx + (-4 if i < 2 else 4)
            d.line([(lx, 29 + bob), (knee_x, 35 + bob), (foot_x, 44)], fill=hx("ink"), width=4)
            d.line([(lx, 29 + bob), (knee_x, 35 + bob), (foot_x, 44)], fill=hx("shadow"), width=2)
        outlined_ellipse(d, (9, 17 + bob, 37, 34 + bob), shell)
        d.ellipse((12, 18 + bob, 34, 27 + bob), fill=hx(trim))
        d.polygon([(19, 18 + bob), (24, 9 + bob), (29, 18 + bob)], fill=hx("cyan_hi" if phase == "recover" else trim), outline=hx("ink"))
        d.ellipse((29, 23 + bob, 34, 28 + bob), fill=hx("cyan_hi" if phase != "tell" else "amber"))
        return im

    shell = "cream" if phase == "hurt" else ("bronze" if kind == "v02" else "leaf")
    ridge = "violet_hi" if kind == "v02" else ("amber" if phase == "tell" else "leaf_hi")
    eye = "amber" if phase == "tell" else ("red_hi" if phase == "attack" else "cyan_hi")
    for i, lx in enumerate((11, 18, 28, 35)):
        sx = lx + (stride if i % 2 == 0 else -stride)
        d.line([(lx, 31 + bob), (sx, 44)], fill=hx("ink"), width=4)
        d.line([(lx, 31 + bob), (sx, 44)], fill=hx("wood_dk"), width=2)
    outlined_ellipse(d, (8, 19 + bob, 37, 36 + bob), shell)
    d.ellipse((11, 20 + bob, 33, 29 + bob), fill=hx("wood_lt" if kind == "v02" else "leaf_md"))
    for sx in (13, 19, 25):
        d.polygon([(sx, 20 + bob), (sx + 3, 12 + bob), (sx + 6, 20 + bob)], fill=hx(ridge), outline=hx("ink"))
    d.polygon([(31, 20 + bob), (41, 24 + bob), (39, 31 + bob), (30, 31 + bob)], fill=hx("cream"), outline=hx("ink"))
    d.ellipse((34, 24 + bob, 38, 28 + bob), fill=hx(eye))
    return im


def build_enemy_sheets() -> None:
    s_forager = Image.new("RGBA", (48 * 6, 32), (0, 0, 0, 0))
    for f in range(6):
        s_forager.paste(draw_forager_48x32(f), (48 * f, 0))
    s_forager.save(OUT / "forager.png")

    for kind, fname in [("forager", "enemy_e01_forager.png"), ("skitter", "enemy_e03_skitter.png"), ("v02", "enemy_v02_forager.png")]:
        sh = Image.new("RGBA", (48 * 12, 48), (0, 0, 0, 0))
        for f in range(12):
            sh.paste(draw_enemy_48x48_variant(kind, f), (48 * f, 0))
        sh.save(OUT / fname)


def draw_stone_masonry(d: ImageDraw.ImageDraw, x0: int, y0: int, x1: int, y1: int, top_cap: bool = True) -> None:
    d.rectangle((x0, y0, x1, y1), fill=hx("stone"), outline=hx("ink"))
    if top_cap:
        d.rectangle((x0 + 1, y0 + 1, x1 - 1, min(y1 - 1, y0 + 5)), fill=hx("stone_top"))
    d.rectangle((x0 + 1, max(y0 + 2, y1 - 6), x1 - 1, y1 - 1), fill=hx("slate"))
    row_h = 8
    start_y = y0 + (6 if top_cap else 2)
    for r_idx, ry in enumerate(range(start_y, y1 - 2, row_h)):
        d.line([(x0 + 1, ry), (x1 - 1, ry)], fill=hx("slate"))
        offset = 10 if r_idx % 2 == 1 else 0
        for bx in range(x0 + 6 + offset, x1 - 4, 18):
            d.line([(bx, ry), (bx, min(y1 - 1, ry + row_h))], fill=hx("slate"))
            if (bx + ry) % 5 == 0:
                hx1 = min(x1 - 2, bx + 11)
                hy1 = min(y1 - 2, ry + 4)
                if hx1 >= bx + 2 and hy1 >= ry + 2:
                    d.rectangle((bx + 2, ry + 2, hx1, hy1), fill=hx("stone_hi"))


def draw_tiled_roof(d: ImageDraw.ImageDraw, pts: list[tuple[int, int]], cols: int = 8) -> None:
    d.polygon(pts, fill=hx("roof"), outline=hx("ink"))
    apex = min(pts, key=lambda p: p[1])
    left_pt = min(pts, key=lambda p: p[0])
    right_pt = max(pts, key=lambda p: p[0])
    base_y = max(p[1] for p in pts)
    ay = apex[1]
    if base_y <= ay + 2:
        return
    # Highlight left slope & shade right slope cleanly clipped inside triangle
    d.polygon([apex, left_pt, (apex[0], base_y)], fill=hx("roof_hi"))
    d.polygon([apex, (apex[0], base_y), right_pt], fill=hx("roof"))
    for y in range(ay + 5, base_y - 1, 6):
        t = (y - ay) / float(base_y - ay)
        xl = int(round(apex[0] + (left_pt[0] - apex[0]) * t)) + 3
        xr = int(round(apex[0] + (right_pt[0] - apex[0]) * t)) - 3
        if xr > xl:
            d.line([(xl, y), (xr, y)], fill=hx("roof_dk"))
            for sx in range(xl + 4 + ((y // 6) % 2) * 5, xr - 3, 10):
                d.line([(sx, max(ay + 3, y - 4)), (sx, y)], fill=hx("roof_dk"))
    d.polygon([left_pt, apex, right_pt], outline=hx("ink"))


def draw_window_warm(d: ImageDraw.ImageDraw, x: int, y: int, w: int, h: int, arched: bool = False) -> None:
    if arched:
        d.ellipse((x - 1, y - 5, x + w + 1, y + 7), fill=hx("ink"))
    d.rectangle((x - 1, y - 1, x + w + 1, y + h + 1), fill=hx("ink"))
    d.rectangle((x, y, x + w, y + h), fill=hx("wood_dk"))
    if arched:
        d.ellipse((x + 1, y - 3, x + w - 1, y + 6), fill=hx("amber"))
        d.ellipse((x + 3, y - 1, x + w - 3, y + 5), fill=hx("glow_warm"))
    d.rectangle((x + 2, y + 2, x + w - 2, y + h - 2), fill=hx("amber"))
    d.rectangle((x + 3, y + 2, x + w - 3, y + h // 2), fill=hx("glow_warm"))
    d.line([(x + w // 2, y), (x + w // 2, y + h - 1)], fill=hx("wood_dk"))
    d.line([(x + 1, y + h // 2), (x + w - 1, y + h // 2)], fill=hx("wood_dk"))
    d.rectangle((x - 2, y + h, x + w + 2, y + h + 2), fill=hx("stone_hi"), outline=hx("ink"))


def build_aether_tree() -> None:
    im, d = new_canvas(320, 256)
    rng = random.Random(101)
    # Roots & gnarled bark trunk
    d.polygon([
        (102, 255), (124, 212), (132, 148), (110, 88), (138, 86),
        (158, 126), (184, 80), (212, 86), (186, 146), (194, 212),
        (220, 255), (176, 246), (160, 252), (142, 246),
    ], fill=hx("wood_dk"), outline=hx("ink"))
    d.polygon([
        (124, 248), (138, 200), (142, 130), (156, 130),
        (170, 202), (188, 248),
    ], fill=hx("wood"))
    for bx, by0, by1 in [(136, 150, 238), (146, 135, 190), (176, 140, 236)]:
        d.line([(bx, by0), (bx - 2, by1)], fill=hx("wood_lt"), width=2)
    # Glowing cyan heart-hollow
    d.ellipse((147, 165, 173, 210), fill=hx("ink"))
    d.ellipse((149, 168, 171, 207), fill=hx("cyan_dk"))
    d.ellipse((152, 173, 168, 201), fill=hx("cyan"))
    d.ellipse((156, 180, 164, 194), fill=hx("cyan_hi"))
    # Organic overlapping leaf puffs rather than giant smooth ellipses
    clusters: list[tuple[int, int, int]] = []
    for cx, cy, rad in [(78, 114, 48), (118, 76, 52), (162, 52, 56), (208, 76, 50), (244, 114, 44), (160, 96, 48)]:
        for _ in range(18):
            ang = rng.uniform(0.0, math.tau)
            dist = rng.uniform(0.0, rad * 0.72)
            px = int(round(cx + math.cos(ang) * dist))
            py = int(round(cy + math.sin(ang) * dist * 0.62))
            pr = rng.randint(12, 22)
            clusters.append((px, py, pr))
    for px, py, pr in clusters:
        d.ellipse((px - pr - 1, py - int(pr * 0.7) - 1, px + pr + 1, py + int(pr * 0.7) + 1), fill=hx("ink"))
    for px, py, pr in clusters:
        d.ellipse((px - pr, py - int(pr * 0.7), px + pr, py + int(pr * 0.7)), fill=hx("leaf_dk"))
    for px, py, pr in clusters:
        d.ellipse((px - pr + 3, py - int(pr * 0.65) + 1, px + pr - 3, py + int(pr * 0.45)), fill=hx("leaf"))
    for px, py, pr in clusters:
        d.ellipse((px - int(pr * 0.65), py - int(pr * 0.55), px + int(pr * 0.5), py), fill=hx("leaf_md"))
        if rng.random() < 0.45:
            col = "cyan_hi" if rng.random() < 0.35 else ("cyan" if rng.random() < 0.4 else "leaf_hi")
            d.ellipse((px - 3, py - 5, px + 2, py - 1), fill=hx(col))
    im.save(OUT / "opening_aether_tree.png")


def build_release_fountain() -> None:
    im, d = new_canvas(128, 96)
    # Stone plinth
    d.rectangle((14, 72, 114, 95), fill=hx("stone"), outline=hx("ink"))
    d.rectangle((18, 74, 110, 80), fill=hx("stone_hi"))
    for x in range(24, 108, 16):
        d.line([(x, 80), (x, 94)], fill=hx("slate"))
    # Glowing cyan basin water
    d.rectangle((22, 62, 106, 73), fill=hx("water_dk"), outline=hx("ink"))
    d.rectangle((24, 64, 104, 71), fill=hx("cyan"))
    d.rectangle((28, 64, 100, 67), fill=hx("cyan_hi"))
    # Brass concentric astrolabe rings around crystal
    d.ellipse((34, 12, 94, 72), outline=hx("ink"), width=5)
    d.ellipse((35, 13, 93, 71), outline=hx("gold"), width=3)
    d.ellipse((43, 18, 85, 66), outline=hx("bronze"), width=2)
    # Floating crystal core
    d.polygon([(64, 22), (75, 42), (64, 60), (53, 42)], fill=hx("cyan"), outline=hx("ink"))
    d.polygon([(64, 25), (71, 42), (64, 55), (58, 42)], fill=hx("cyan_hi"))
    d.rectangle((61, 56, 67, 70), fill=hx("cyan_hi"))
    im.save(OUT / "opening_release_fountain.png")


def build_buildings() -> None:
    # 1. Guild Hall (224x168): grounded stone hall, arched bright entrance, dual Guild banners, clock/belfry turret
    im, d = new_canvas(224, 168)
    draw_stone_masonry(d, 8, 136, 216, 167, True)
    d.rectangle((16, 66, 208, 136), fill=hx("warm_wall"), outline=hx("ink"))
    draw_stone_masonry(d, 16, 114, 208, 136, False)
    for bx in (16, 68, 152, 204):
        d.rectangle((bx, 66, bx + 5, 136), fill=hx("wood_dk"), outline=hx("ink"))
    draw_tiled_roof(d, [(6, 68), (112, 24), (218, 68)])
    draw_tiled_roof(d, [(72, 62), (112, 16), (152, 62)])
    # Center clock/sunwheel rose window & grand arched glowing Guild entrance
    d.ellipse((96, 30, 128, 62), fill=hx("wood_dk"), outline=hx("ink"))
    d.ellipse((99, 33, 125, 59), fill=hx("amber"))
    d.ellipse((103, 37, 121, 55), fill=hx("glow_warm"))
    d.ellipse((99, 33, 125, 59), outline=hx("gold"), width=2)
    d.polygon([(86, 136), (86, 94), (96, 80), (128, 80), (138, 94), (138, 136)], fill=hx("slate"), outline=hx("ink"))
    d.polygon([(92, 136), (92, 98), (102, 86), (122, 86), (132, 98), (132, 136)], fill=hx("amber"), outline=hx("wood_dk"))
    d.rectangle((98, 98, 126, 136), fill=hx("glow_warm"))
    for wx in (30, 50, 158, 180):
        draw_window_warm(d, wx, 82, 14, 20, True)
    for bx in (72, 142):
        d.polygon([(bx, 72), (bx + 12, 72), (bx + 12, 108), (bx + 6, 101), (bx, 108)], fill=hx("red"), outline=hx("ink"))
        d.line([(bx + 6, 78), (bx + 6, 96)], fill=hx("gold_hi"))
    im.save(OUT / "opening_guild_hall.png")

    # 2. Orphanage Hill House (168x136): cozy stone-timber cottage with warm glowing porch & laundry balcony
    im, d = new_canvas(168, 136)
    draw_stone_masonry(d, 8, 114, 160, 135, True)
    d.rectangle((14, 54, 154, 114), fill=hx("cream"), outline=hx("ink"))
    draw_stone_masonry(d, 14, 96, 154, 114, False)
    for bx in (14, 58, 110, 150):
        d.rectangle((bx, 54, bx + 4, 114), fill=hx("wood"), outline=hx("ink"))
    draw_stone_masonry(d, 124, 14, 138, 48, False)
    draw_tiled_roof(d, [(4, 56), (84, 18), (164, 56)])
    draw_window_warm(d, 26, 68, 16, 18, False)
    draw_window_warm(d, 72, 66, 20, 20, True)
    draw_window_warm(d, 124, 68, 16, 18, False)
    d.rectangle((112, 92, 132, 114), fill=hx("wood_dk"), outline=hx("ink"))
    d.rectangle((115, 95, 129, 114), fill=hx("amber"))
    d.line([(20, 56), (62, 56)], fill=hx("wood_lt"), width=3)
    d.line([(22, 48), (58, 48)], fill=hx("ink"))
    d.rectangle((26, 48, 33, 55), fill=hx("red_hi"), outline=hx("ink"))
    d.rectangle((38, 48, 45, 56), fill=hx("cyan_hi"), outline=hx("ink"))
    d.rectangle((49, 48, 55, 54), fill=hx("cream"), outline=hx("ink"))
    im.save(OUT / "opening_orphanage.png")

    # 3. Artificer Workshop Terrace (192x136): forge bay, striped canvas awning, anvil, target backstop
    im, d = new_canvas(192, 136)
    draw_stone_masonry(d, 6, 114, 186, 135, True)
    d.rectangle((12, 50, 134, 114), fill=hx("wood_dk"), outline=hx("ink"))
    d.rectangle((18, 56, 128, 114), fill=hx("wood"))
    draw_tiled_roof(d, [(4, 52), (72, 18), (144, 52)])
    d.polygon([(26, 114), (26, 80), (36, 70), (58, 70), (68, 80), (68, 114)], fill=hx("slate"), outline=hx("ink"))
    d.rectangle((33, 82, 61, 112), fill=hx("amber"))
    d.rectangle((38, 90, 56, 112), fill=hx("glow_warm"))
    draw_window_warm(d, 88, 66, 26, 20, False)
    for i in range(6):
        col = "red" if i % 2 == 0 else "cream"
        d.polygon([
            (118 + i * 10, 62), (128 + i * 10, 62),
            (131 + i * 10, 74), (121 + i * 10, 74),
        ], fill=hx(col), outline=hx("ink"))
    d.line([(178, 74), (178, 114)], fill=hx("wood_lt"), width=3)
    draw_stone_masonry(d, 156, 80, 186, 114, True)
    outlined_ellipse(d, (158, 86, 174, 102), "cream")
    d.ellipse((162, 90, 170, 98), fill=hx("red"))
    d.point((166, 94), fill=hx("cyan_hi"))
    im.save(OUT / "opening_workshop.png")


def build_arch_and_landmarks() -> None:
    im, d = new_canvas(128, 96)
    draw_stone_masonry(d, 0, 0, 127, 95, True)
    for rx in range(6, 126, 16):
        d.rectangle((rx, 2, rx + 4, 15), fill=hx("stone_hi"), outline=hx("ink"))
    d.pieslice((22, 34, 106, 118), 180, 360, fill=(0, 0, 0, 0))
    d.rectangle((22, 76, 106, 95), fill=(0, 0, 0, 0))
    d.arc((20, 32, 108, 120), 180, 360, fill=hx("ink"), width=4)
    d.arc((22, 34, 106, 118), 180, 360, fill=hx("stone_hi"), width=2)
    for vx, vy, vh in [(12, 18, 30), (58, 22, 18), (112, 18, 36)]:
        d.rectangle((vx, vy, vx + 4, vy + vh), fill=hx("leaf"))
        d.rectangle((vx + 1, vy, vx + 3, vy + vh - 4), fill=hx("leaf_hi"))
    im.save(OUT / "opening_arch_bridge.png")

    # Skyhunt Tower Spire (128x192)
    im, d = new_canvas(128, 192)
    draw_stone_masonry(d, 20, 134, 108, 191, True)
    d.rectangle((28, 80, 100, 134), fill=hx("wood_dk"), outline=hx("ink"))
    d.rectangle((34, 86, 94, 130), fill=hx("wood"))
    d.line([(34, 86), (94, 130)], fill=hx("wood_dk"), width=3)
    d.line([(94, 86), (34, 130)], fill=hx("wood_dk"), width=3)
    draw_window_warm(d, 52, 96, 24, 24, True)
    # Mid observation deck sitting flush on upper timber
    d.rectangle((14, 72, 114, 82), fill=hx("wood_lt"), outline=hx("ink"))
    d.rectangle((22, 54, 106, 72), fill=hx("wood_dk"), outline=hx("ink"))
    d.rectangle((28, 56, 100, 72), fill=hx("wood"))
    for px in (22, 62, 102):
        d.rectangle((px, 50, px + 4, 72), fill=hx("wood_lt"), outline=hx("ink"))
    draw_tiled_roof(d, [(14, 54), (64, 28), (114, 54)])
    # Crowning brass armillary Skyhunt Ring anchored cleanly at roof apex!
    d.ellipse((42, 2, 86, 44), outline=hx("ink"), width=5)
    d.ellipse((43, 3, 85, 43), outline=hx("gold_hi"), width=3)
    d.ellipse((50, 8, 78, 38), outline=hx("bronze"), width=2)
    d.ellipse((58, 17, 70, 29), fill=hx("cyan_hi"), outline=hx("ink"))
    im.save(OUT / "opening_skyhunt_tower.png")

    # Hunter's Reach Warp Ring Monument (112x120)
    im, d = new_canvas(112, 120)
    d.rectangle((12, 98, 100, 119), fill=hx("stone"), outline=hx("ink"))
    d.ellipse((14, 12, 98, 96), outline=hx("ink"), width=14)
    d.ellipse((16, 14, 96, 94), outline=hx("stone"), width=10)
    d.ellipse((20, 18, 92, 90), outline=hx("stone_hi"), width=3)
    # Glowing fracture core
    d.ellipse((28, 26, 84, 82), fill=hx("violet_dk", 190))
    d.ellipse((38, 36, 74, 72), fill=hx("violet", 210))
    d.ellipse((48, 46, 64, 62), fill=hx("cyan_hi", 240))
    im.save(OUT / "opening_warp_ring.png")


def build_parallax_and_foreground() -> None:
    # Desaturated misty far aqueduct silhouettes (320x128)
    im, d = new_canvas(320, 128)
    col = (122, 152, 182, 155)
    hi = (158, 188, 212, 145)
    d.rectangle((0, 96, 319, 127), fill=col)
    # Aqueduct arches on left-center
    d.rectangle((20, 56, 172, 68), fill=col)
    d.line([(20, 56), (172, 56)], fill=hi)
    for ax in range(28, 160, 26):
        d.rectangle((ax, 68, ax + 10, 96), fill=col)
        d.arc((ax + 10, 62, ax + 26, 78), 180, 360, fill=col, width=4)
    # Far sanctuary spires on right
    d.polygon([(218, 96), (226, 32), (234, 96)], fill=col)
    d.polygon([(242, 96), (254, 18), (266, 96)], fill=col)
    d.ellipse((245, 22, 263, 40), outline=hi, width=2)
    d.rectangle((276, 52, 304, 96), fill=col)
    im.save(OUT / "opening_far_aqueduct.png")

    # Foreground framing canopy leaves & wisteria vines (160x96, natural scalloped leaf canopy)
    im, d = new_canvas(160, 96)
    rng = random.Random(7)
    for cx, cy, rx, ry in [(16, 12, 24, 18), (44, 10, 26, 16), (76, 8, 24, 14), (108, 6, 20, 10), (16, 34, 20, 16), (38, 26, 20, 14)]:
        d.ellipse((cx - rx - 1, cy - ry - 1, cx + rx + 1, cy + ry + 1), fill=hx("ink"))
    for cx, cy, rx, ry in [(16, 12, 24, 18), (44, 10, 26, 16), (76, 8, 24, 14), (108, 6, 20, 10), (16, 34, 20, 16), (38, 26, 20, 14)]:
        d.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=hx("leaf_dk"))
        d.ellipse((cx - rx + 4, cy - ry + 2, cx + rx - 4, cy + ry - 5), fill=hx("leaf"))
    for vx, vh in [(20, 48), (38, 60), (62, 40), (88, 28)]:
        d.line([(vx, 8), (vx, 8 + vh)], fill=hx("leaf"))
        for y in range(14, 8 + vh, 5):
            d.ellipse((vx - 3, y, vx + 3, y + 4), fill=hx("blossom" if rng.random() < 0.7 else "blossom_hi"))
    im.save(OUT / "opening_foreground_leaves.png")


def build_props_and_pickups() -> None:
    # Brook Drawbridge (320x32)
    im, d = new_canvas(320, 32)
    d.rectangle((0, 0, 319, 14), fill=hx("wood_lt"), outline=hx("ink"))
    d.rectangle((0, 2, 319, 6), fill=hx("wood_hi"))
    for px in range(0, 320, 16):
        d.line([(px, 0), (px, 14)], fill=hx("wood_dk"))
    d.rectangle((0, 14, 319, 20), fill=hx("slate"), outline=hx("ink"))
    for x in range(16, 304, 48):
        d.line([(x, 14), (x + 24, 31)], fill=hx("silver_dk"), width=3)
        d.line([(x + 48, 14), (x + 24, 31)], fill=hx("silver_dk"), width=3)
    im.save(OUT / "opening_brook_bridge.png")

    # Maintenance Portcullis Gate (24x64)
    im, d = new_canvas(24, 64)
    d.rectangle((0, 0, 23, 63), fill=hx("shadow"), outline=hx("ink"))
    d.rectangle((2, 2, 21, 6), fill=hx("gold"))
    for bx in (5, 11, 17):
        d.rectangle((bx, 6, bx + 2, 60), fill=hx("silver"), outline=hx("ink"))
    for ry in (18, 36, 52):
        d.rectangle((2, ry, 21, ry + 3), fill=hx("bronze"), outline=hx("ink"))
    d.ellipse((8, 26, 16, 34), fill=hx("amber"), outline=hx("ink"))
    im.save(OUT / "opening_portcullis.png")

    # Warp Fracture Barrier Wall (36x144)
    im, d = new_canvas(36, 144)
    d.rectangle((6, 0, 29, 143), fill=hx("violet_dk", 215), outline=hx("ink"))
    d.rectangle((12, 0, 23, 143), fill=hx("violet", 225))
    d.rectangle((16, 0, 19, 143), fill=hx("cyan_hi", 230))
    for sy in range(12, 136, 22):
        d.polygon([(4, sy), (18, sy - 8), (32, sy), (18, sy + 8)], fill=hx("violet_hi", 220), outline=hx("ink"))
    im.save(OUT / "opening_warp_seal.png")

    # Sanctuary Bench + Warm Lantern Post (56x48)
    im, d = new_canvas(56, 48)
    # Lantern post left
    d.rectangle((10, 8, 13, 47), fill=hx("slate"), outline=hx("ink"))
    d.rectangle((8, 6, 19, 9), fill=hx("stone_hi"))
    d.rectangle((16, 9, 22, 17), fill=hx("amber"), outline=hx("ink"))
    d.rectangle((17, 11, 21, 15), fill=hx("glow_warm"))
    # Stone & wood bench right
    d.rectangle((25, 29, 53, 35), fill=hx("wood_lt"), outline=hx("ink"))
    d.rectangle((24, 35, 54, 39), fill=hx("wood"), outline=hx("ink"))
    d.rectangle((27, 39, 31, 47), fill=hx("stone"), outline=hx("ink"))
    d.rectangle((47, 39, 51, 47), fill=hx("stone"), outline=hx("ink"))
    im.save(OUT / "opening_bench_lantern.png")

    # Pickup & Relic Icon Sheet (8 icons of 24x24 -> 192x24)
    sheet = Image.new("RGBA", (24 * 8, 24), (0, 0, 0, 0))
    # 0: AR lore tome (warm paper + gold binding)
    im0, d0 = new_canvas(24, 24)
    d0.rectangle((5, 4, 18, 20), fill=hx("gold"), outline=hx("ink"))
    d0.rectangle((7, 6, 17, 18), fill=hx("cream"))
    d0.rectangle((10, 9, 15, 11), fill=hx("amber"))
    sheet.paste(im0, (0, 0))
    # 1: DAWN slate (stone + glowing dawn rune)
    im1, d1 = new_canvas(24, 24)
    d1.polygon([(6, 19), (6, 7), (12, 3), (18, 7), (18, 19)], fill=hx("stone"), outline=hx("ink"))
    d1.ellipse((9, 8, 15, 14), fill=hx("gold_hi"))
    sheet.paste(im1, (24, 0))
    # 2: MEM crystal (amber memory shard)
    im2, d2 = new_canvas(24, 24)
    d2.polygon([(12, 2), (19, 11), (12, 21), (5, 11)], fill=hx("amber"), outline=hx("ink"))
    d2.polygon([(12, 5), (16, 11), (12, 17), (8, 11)], fill=hx("glow_warm"))
    sheet.paste(im2, (48, 0))
    # 3: SHD Echo shard (cyan diamond crystal)
    im3, d3 = new_canvas(24, 24)
    d3.polygon([(12, 2), (19, 11), (12, 21), (5, 11)], fill=hx("cyan"), outline=hx("ink"))
    d3.polygon([(12, 5), (15, 11), (12, 17), (9, 11)], fill=hx("cyan_hi"))
    sheet.paste(im3, (72, 0))
    # 4: BP upgrade gear module
    im4, d4 = new_canvas(24, 24)
    outlined_ellipse(d4, (5, 5, 19, 19), "gold")
    d4.ellipse((9, 9, 15, 15), fill=hx("cyan_hi"))
    sheet.paste(im4, (96, 0))
    # 5: MAP chart scroll
    im5, d5 = new_canvas(24, 24)
    d5.rectangle((4, 6, 19, 18), fill=hx("cream"), outline=hx("ink"))
    d5.rectangle((3, 5, 6, 19), fill=hx("wood_lt"), outline=hx("ink"))
    d5.line([(8, 10), (15, 14)], fill=hx("red"))
    sheet.paste(im5, (120, 0))
    # 6: WPN Rifle Case (WPN01..03)
    im6, d6 = new_canvas(24, 24)
    d6.rectangle((2, 7, 21, 18), fill=hx("slate"), outline=hx("ink"))
    d6.rectangle((5, 10, 18, 14), fill=hx("cyan_hi"))
    d6.rectangle((9, 5, 14, 8), fill=hx("gold"), outline=hx("ink"))
    sheet.paste(im6, (144, 0))
    # 7: Pogo Echo Blossom (floral teal bounce bud)
    im7, d7 = new_canvas(24, 24)
    outlined_ellipse(d7, (5, 7, 19, 20), "cyan_dk")
    d7.polygon([(12, 2), (17, 10), (12, 16), (7, 10)], fill=hx("cyan_hi"), outline=hx("ink"))
    sheet.paste(im7, (168, 0))
    sheet.save(OUT / "opening_pickups.png")

    # Radial Glow Light Sprite (128x128 smooth soft additive gradient)
    glow = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
    px = glow.load()
    for y in range(128):
        for x in range(128):
            dx = (x - 63.5) / 63.5
            dy = (y - 63.5) / 63.5
            r = math.sqrt(dx * dx + dy * dy)
            if r < 1.0:
                a = int(pow(1.0 - r, 2.2) * 210)
                px[x, y] = (255, 255, 255, a)
    glow.save(OUT / "light_glow.png")

    # Seamless Dark Forest Earth Strata Tile (48x48, no grass tips!)
    earth_im = Image.new("RGBA", (48, 48), (34, 30, 26, 255))
    ed = ImageDraw.Draw(earth_im)
    erng = random.Random(29)
    for _ in range(44):
        ex = erng.randint(0, 44)
        ey = erng.randint(0, 44)
        ew = erng.randint(4, 9)
        eh = erng.randint(3, 6)
        col = erng.choice(["#2a2621", "#312c26", "#3d372f", "#24211d"])
        ed.rectangle((ex, ey, min(47, ex + ew), min(47, ey + eh)), fill=col)
    for _ in range(14):
        px_e = erng.randint(2, 43)
        py_e = erng.randint(2, 43)
        ed.ellipse((px_e, py_e, px_e + 3, py_e + 2), fill="#4a463d")
    earth_im.save(OUT / "opening_forest_earth.png")

    # Warm Guild Interior Wainscot & Plaster Wall Tile (48x48)
    wall_im = Image.new("RGBA", (48, 48), (94, 79, 64, 255))
    wd = ImageDraw.Draw(wall_im)
    for wy in range(0, 48, 12):
        wd.line([(0, wy), (47, wy)], fill="#4a3b2e")
    for wx in range(0, 48, 16):
        wd.line([(wx, 0), (wx, 47)], fill="#584738")
    wd.rectangle((0, 0, 47, 5), fill="#735a44")
    wall_im.save(OUT / "opening_interior_wall.png")

    # Brass Survey Observation Spyglass on Tripod (24x24)
    spy_im, sd = new_canvas(24, 24)
    sd.line([(12, 11), (6, 23)], fill=hx("wood_dk"), width=2)
    sd.line([(12, 11), (18, 23)], fill=hx("wood_dk"), width=2)
    sd.line([(12, 11), (12, 23)], fill=hx("wood"), width=2)
    sd.line([(5, 13), (20, 7)], fill=hx("ink"), width=5)
    sd.line([(5, 13), (19, 7)], fill=hx("gold"), width=3)
    sd.ellipse((18, 5, 22, 9), fill=hx("cyan_hi"), outline=hx("ink"))
    spy_im.save(OUT / "opening_survey_spyglass.png")

    # Ambient Opening Wildlife Strip (3 slots x 32x24 -> 96x24): Meadow Deer, Bristle Hare, Copperwing Finch
    wild = Image.new("RGBA", (96, 24), (0, 0, 0, 0))
    im_d, dd = new_canvas(32, 24)
    dd.line([(10, 15), (10, 23)], fill=hx("ink"), width=2)
    dd.line([(20, 15), (20, 23)], fill=hx("ink"), width=2)
    dd.ellipse((8, 10, 23, 17), fill=hx("wood_lt"), outline=hx("ink"))
    dd.polygon([(20, 12), (24, 5), (28, 7), (25, 13)], fill=hx("wood_hi"), outline=hx("ink"))
    dd.line([(23, 5), (21, 1)], fill=hx("cream"))
    dd.line([(23, 5), (25, 1)], fill=hx("cream"))
    wild.paste(im_d, (0, 0))
    im_h, dh = new_canvas(32, 24)
    dh.ellipse((10, 14, 21, 22), fill=hx("warm_wall"), outline=hx("ink"))
    dh.line([(16, 14), (15, 8)], fill=hx("warm_wall"), width=2)
    dh.line([(19, 14), (19, 9)], fill=hx("warm_wall"), width=2)
    wild.paste(im_h, (32, 0))
    im_f, df = new_canvas(32, 24)
    df.ellipse((11, 11, 21, 18), fill=hx("cyan"), outline=hx("ink"))
    df.polygon([(8, 12), (16, 6), (17, 13)], fill=hx("gold_hi"), outline=hx("ink"))
    df.point((20, 13), fill=hx("amber"))
    wild.paste(im_f, (64, 0))
    wild.save(OUT / "opening_wildlife.png")


def build_contact_preview() -> None:
    files = [
        ("aster_idle", OUT / "aster_idle.png"),
        ("aster_run", OUT / "aster_run.png"),
        ("aster_blade", OUT / "aster_blade.png"),
        ("enemy_e01", OUT / "enemy_e01_forager.png"),
        ("enemy_e03", OUT / "enemy_e03_skitter.png"),
        ("release_fountain", OUT / "opening_release_fountain.png"),
        ("orphanage", OUT / "opening_orphanage.png"),
        ("workshop", OUT / "opening_workshop.png"),
        ("arch_bridge", OUT / "opening_arch_bridge.png"),
        ("warp_ring", OUT / "opening_warp_ring.png"),
        ("pickups", OUT / "opening_pickups.png"),
    ]
    sheet = Image.new("RGBA", (920, 520), (24, 34, 48, 255))
    x, y, row_h = 12, 12, 0
    for _, path in files:
        im = Image.open(path).convert("RGBA")
        if x + im.width + 12 > 908:
            x = 12
            y += row_h + 12
            row_h = 0
        if y + im.height <= 508:
            sheet.alpha_composite(im, (x, y))
        x += im.width + 12
        row_h = max(row_h, im.height)
    sheet.save(PRE / "opening_art_contact.png")


def main() -> None:
    build_aster_sheets()
    build_enemy_sheets()
    build_aether_tree()
    build_release_fountain()
    build_buildings()
    build_arch_and_landmarks()
    build_parallax_and_foreground()
    build_props_and_pickups()
    build_contact_preview()
    print("OPENING_ART_BUILT ok")


if __name__ == "__main__":
    main()
