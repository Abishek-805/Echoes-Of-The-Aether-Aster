"""Phase VII-A Aster Character Art & 23-Animation Pixel-Art Production Generator.

Generates expressive, articulated 48x56 sprite sheets for all 23 Aster states
(22 canonical clips + `ledge_mantle`), featuring:
- Articulated torso pitch, head bob/tilt, blinking eyes, swept chestnut hair
- Dynamic 3-segment crimson scarf with pose-specific trail & whip arcs
- Two-bone articulated legs (hip -> knee -> ankle) with near/far depth shading
- Anticipated, smeared, and recovered melee swings (`blade`, `blade_up`,
  `blade_down`, `pogo`) with contoured Aether crescent arcs
- Directional carbine aiming (`fire`, `fire_up`, `fire_down`) with muzzle recoil
- Crisp horizontal air/ground `dodge`, braced `wall_slide`, explosive `wall_jump`,
  and `ledge_mantle` vault frames
- Preview contact sheet saved to `art/previews/aster_sheet_v2.png`

Run: python tools/build_aster_art.py
"""
from __future__ import annotations
from pathlib import Path
from PIL import Image, ImageDraw
import math

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "art/runtime"
PRE = ROOT / "art/previews"
OUT.mkdir(parents=True, exist_ok=True)
PRE.mkdir(parents=True, exist_ok=True)

PAL = {
    "ink": (18, 24, 36, 255),
    "shadow": (28, 38, 56, 255),
    "slate_dk": (42, 57, 76, 255),
    "slate": (64, 86, 108, 255),
    "steel_dk": (90, 110, 126, 255),
    "steel": (152, 174, 186, 255),
    "steel_hi": (218, 232, 234, 255),
    "bronze_dk": (88, 56, 32, 255),
    "bronze": (148, 102, 54, 255),
    "gold": (214, 164, 76, 255),
    "gold_hi": (244, 212, 126, 255),
    "wood_dk": (62, 40, 32, 255),
    "wood": (108, 70, 50, 255),
    "scarf_dk": (110, 30, 42, 255),
    "scarf": (188, 52, 64, 255),
    "scarf_hi": (232, 96, 98, 255),
    "skin_sh": (182, 124, 92, 255),
    "skin": (224, 172, 132, 255),
    "skin_hi": (246, 204, 168, 255),
    "hair_dk": (44, 28, 26, 255),
    "hair": (82, 54, 44, 255),
    "hair_hi": (124, 84, 68, 255),
    "cyan_dk": (32, 108, 126, 255),
    "cyan": (72, 206, 202, 255),
    "cyan_hi": (176, 248, 238, 255),
    "violet_dk": (62, 34, 96, 255),
    "violet": (128, 74, 204, 255),
    "violet_hi": (208, 148, 255, 255),
    "white": (255, 255, 255, 255),
}


def rot(px: float, py: float, deg: float) -> tuple[float, float]:
    r = math.radians(deg)
    c, s = math.cos(r), math.sin(r)
    return (px * c - py * s, px * s + py * c)


def draw_seg(d: ImageDraw.ImageDraw, p0: tuple[float, float], p1: tuple[float, float], w: int, col: tuple[int, int, int, int], outline: bool = True) -> None:
    x0, y0 = round(p0[0]), round(p0[1])
    x1, y1 = round(p1[0]), round(p1[1])
    if outline:
        d.line([(x0, y0), (x1, y1)], fill=PAL["ink"], width=w + 2)
    d.line([(x0, y0), (x1, y1)], fill=col, width=w)


def draw_poly_rot(d: ImageDraw.ImageDraw, pivot: tuple[float, float], deg: float, pts: list[tuple[float, float]], fill: tuple[int, int, int, int], outline: tuple[int, int, int, int] | None = None) -> None:
    world = []
    for x, y in pts:
        rx, ry = rot(x, y, deg)
        world.append((round(pivot[0] + rx), round(pivot[1] + ry)))
    d.polygon(world, fill=fill, outline=outline)


def add_pixel_outline(im: Image.Image, ink: tuple[int, int, int, int] = PAL["ink"]) -> Image.Image:
    """Clean 1px dark silhouette outline around opaque pixels for crisp pixel-art read."""
    w, h = im.size
    src = im.load()
    out = im.copy()
    dst = out.load()
    for y in range(h):
        for x in range(w):
            if src[x, y][3] == 0:
                for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                    if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] > 200:
                        dst[x, y] = ink
                        break
    return out


def frame_params(action: str, f: int, n: int) -> dict:
    # Joint conventions (pixels relative to pelvis at p):
    # thigh_deg / shin_deg: 0 = straight down (+Y), positive = forward (+X), negative = backward (-X)
    t = f / max(1, n)
    p = {
        "px": 22.0, "py": 35.0,
        "torso_deg": 4.0, "head_deg": 0.0,
        "blink": False,
        "f_thigh": 10.0, "f_shin": -6.0,
        "b_thigh": -10.0, "b_shin": -14.0,
        "arm_mode": "rifle",  # rifle | rifle_up | rifle_down | blade | wall | reach | heal | echo | hurt
        "weapon_deg": 0.0,
        "recoil": 0.0,
        "scarf": [(-6, -2), (-13, 2), (-18, 6)],
        "aura": None,
        "smear": None,
        "flash": False,
        "ghost_tint": None,
    }

    if action == "idle":
        breath = math.sin(t * math.tau)
        p["py"] = 35.0 + (1.0 if f in (1, 2) else 0.0)
        p["torso_deg"] = 2.0 + breath * 1.5
        p["blink"] = (f == 2)
        p["weapon_deg"] = 4.0 + breath * 2.0
        p["scarf"] = [(-5, 0), (-11, 4 + breath), (-14, 10 + breath * 1.5)]
    elif action == "run":
        # True 8-frame contact/down/pass/high stride cycle
        cycle = [
            (22, 34.5, 22,  36, -10, -28, -32, [(-6, -2), (-15, 0), (-21, 3)]),  # contact
            (23, 36.2, 26,  14,  -6, -10, -34, [(-6, -1), (-14, 2), (-21, 1)]),  # down
            (23, 35.0, 24,  -8, -12,  16, -26, [(-6, -2), (-15, -1), (-22, 2)]), # pass
            (22, 33.2, 20, -28, -32,  38,  -8, [(-6, -3), (-14, -1), (-20, 4)]), # high
            (22, 34.5, 22, -28, -32,  36, -10, [(-6, -2), (-15, 1), (-22, 2)]),  # contact opp
            (23, 36.2, 26, -10, -34,  14,  -6, [(-6, -1), (-14, 0), (-21, 3)]),  # down opp
            (23, 35.0, 24,  16, -26,  -8, -12, [(-6, -2), (-15, 2), (-21, 0)]),  # pass opp
            (22, 33.2, 20,  38,  -8, -28, -32, [(-6, -3), (-14, 1), (-20, 4)]),  # high opp
        ]
        c = cycle[f % len(cycle)]
        p["px"], p["py"], p["torso_deg"] = c[0], c[1], c[2]
        p["head_deg"] = -6.0
        p["f_thigh"], p["f_shin"], p["b_thigh"], p["b_shin"] = c[3], c[4], c[5], c[6]
        p["scarf"] = c[7]
        p["weapon_deg"] = 12.0 + math.sin(t * math.tau) * 5.0
    elif action == "turn":
        p["py"] = 36.0
        p["torso_deg"] = -14.0 if f == 0 else 16.0
        p["head_deg"] = -8.0 if f == 0 else 6.0
        p["f_thigh"], p["f_shin"] = (28, -18) if f == 0 else (-18, -10)
        p["b_thigh"], p["b_shin"] = (-20, -10) if f == 0 else (30, -12)
        p["scarf"] = [(4, -1), (13, -3), (19, 1)] if f == 0 else [(-6, -2), (-15, -3), (-21, 0)]
        p["weapon_deg"] = -10.0 if f == 0 else 10.0
    elif action == "jump":
        seq = [
            (37.5, 10,  26, -36, -14, -30, [(-5, 1), (-11, 5), (-15, 9)]),    # squash launch
            (31.5, 12,  46, -68, -26, -18, [(-5, 0), (-12, 6), (-16, 13)]),   # rising burst
            (30.0,  8,  34, -56, -22, -26, [(-5, 0), (-12, 7), (-15, 14)]),   # ascent tuck
            (31.0,  4,  24, -40, -16, -32, [(-5, -1), (-11, 6), (-14, 11)]),  # apex float
        ]
        s = seq[f % len(seq)]
        p["py"], p["torso_deg"], p["f_thigh"], p["f_shin"], p["b_thigh"], p["b_shin"], p["scarf"] = s
    elif action == "double_jump":
        p["py"] = 29.0 + (f % 2) * 1.5
        p["torso_deg"] = 18.0 - f * 4.0
        p["f_thigh"], p["f_shin"] = 56.0, -82.0
        p["b_thigh"], p["b_shin"] = -14.0, -52.0
        p["scarf"] = [(-5, 1), (-12, 8), (-16, 15)]
        p["aura"] = "jet"
    elif action == "fall":
        p["py"] = 33.0 + (f % 2)
        p["torso_deg"] = -8.0
        p["head_deg"] = 6.0
        p["f_thigh"], p["f_shin"] = 22.0, -28.0
        p["b_thigh"], p["b_shin"] = -26.0, -18.0
        p["weapon_deg"] = 18.0
        w = (f % 3) * 2
        p["scarf"] = [(-4, -3), (-11, -11 - w), (-15, -17 - w)]
    elif action == "land":
        crouch = [4.0, 2.5, 0.5][min(f, 2)]
        p["py"] = 35.0 + crouch
        p["torso_deg"] = 14.0 if f < 2 else 4.0
        p["f_thigh"], p["f_shin"] = (36, -60) if f < 2 else (14, -14)
        p["b_thigh"], p["b_shin"] = (-26, -32) if f < 2 else (-10, -12)
        p["scarf"] = [(-5, 0), (-13, -1 + f * 2), (-18, 4 + f * 2)]
    elif action == "wall_slide":
        p["px"] = 24.0
        p["py"] = 34.0 + (f % 2)
        p["torso_deg"] = -10.0
        p["head_deg"] = -6.0
        p["arm_mode"] = "wall"
        p["f_thigh"], p["f_shin"] = 44.0, -76.0
        p["b_thigh"], p["b_shin"] = -10.0, -34.0
        p["scarf"] = [(-4, -2), (-11, -10 - (f % 2) * 2), (-16, -15)]
        p["aura"] = "wall_sparks"
    elif action == "wall_jump":
        p["py"] = 31.0
        p["torso_deg"] = 22.0
        p["head_deg"] = -8.0
        p["f_thigh"], p["f_shin"] = 48.0, -68.0
        p["b_thigh"], p["b_shin"] = -38.0, -6.0
        p["scarf"] = [(-6, 0), (-14, 7), (-20, 12)]
        p["aura"] = "burst"
    elif action == "ledge_mantle":
        if f == 0:
            p["py"], p["torso_deg"], p["arm_mode"] = 38.0, 22.0, "reach"
            p["f_thigh"], p["f_shin"] = 58.0, -72.0
            p["b_thigh"], p["b_shin"] = -20.0, -24.0
        elif f == 1:
            p["py"], p["torso_deg"], p["arm_mode"] = 34.0, 26.0, "reach"
            p["f_thigh"], p["f_shin"] = 44.0, -48.0
            p["b_thigh"], p["b_shin"] = -14.0, -18.0
        else:
            p["py"], p["torso_deg"], p["arm_mode"] = 35.0, 8.0, "rifle"
            p["f_thigh"], p["f_shin"] = 18.0, -22.0
            p["b_thigh"], p["b_shin"] = -12.0, -14.0
        p["scarf"] = [(-6, 0), (-14, 3), (-19, 7)]
    elif action == "dodge":
        # Low horizontal aerodynamic dash streak with swept cape & Aether booster plume
        p["px"] = 25.0
        p["py"] = 36.0
        p["torso_deg"] = 42.0
        p["head_deg"] = -26.0
        p["f_thigh"], p["f_shin"] = 42.0, -78.0
        p["b_thigh"], p["b_shin"] = -64.0, -12.0
        p["weapon_deg"] = 6.0
        p["scarf"] = [(-7, -1), (-16, -2 + (f % 2)), (-24, -1 - (f % 2))]
        p["aura"] = "dash"
    elif action in ("blade", "blade_up", "blade_down", "pogo"):
        p["arm_mode"] = "blade"
        p["smear"] = action
        if action == "blade":
            if f == 0:
                p["px"], p["py"], p["torso_deg"], p["weapon_deg"] = 22.0, 35.5, -18.0, -145.0
                p["f_thigh"], p["f_shin"], p["b_thigh"], p["b_shin"] = 14, -22, -26, -12
            elif f == 1:
                p["px"], p["py"], p["torso_deg"], p["weapon_deg"] = 21.0, 35.0, 10.0, -60.0
                p["f_thigh"], p["f_shin"], p["b_thigh"], p["b_shin"] = 28, -28, -32, -8
            elif f in (2, 3):
                p["px"], p["py"], p["torso_deg"], p["weapon_deg"] = 20.0, 35.5, 24.0, 8.0 if f == 2 else 24.0
                p["f_thigh"], p["f_shin"], p["b_thigh"], p["b_shin"] = 36, -34, -38, -6
            else:
                p["px"], p["py"], p["torso_deg"], p["weapon_deg"] = 21.0, 35.0, 10.0, 42.0 if f == 4 else 16.0
                p["f_thigh"], p["f_shin"], p["b_thigh"], p["b_shin"] = 18, -16, -18, -12
        elif action == "blade_up":
            ang_seq = [-175.0, -135.0, -90.0, -68.0, -82.0, -105.0]
            p["torso_deg"] = -14.0 if f in (2, 3) else -4.0
            p["head_deg"] = -16.0
            p["weapon_deg"] = ang_seq[f % 6]
            p["f_thigh"], p["f_shin"], p["b_thigh"], p["b_shin"] = 20, -24, -18, -14
        else:  # blade_down or pogo
            ang_seq = [20.0, 58.0, 90.0, 112.0, 95.0, 75.0]
            p["py"] = 31.0 if action == "pogo" else 33.0
            p["torso_deg"] = 16.0
            p["head_deg"] = 12.0
            p["weapon_deg"] = ang_seq[f % len(ang_seq)]
            p["f_thigh"], p["f_shin"], p["b_thigh"], p["b_shin"] = 46, -72, -16, -42
            if action == "pogo":
                p["aura"] = "burst"
        p["scarf"] = [(-6, -1), (-15, 2), (-21, 6)]
    elif action == "fire":
        p["recoil"] = 2.5 if f in (0, 1) else 0.5
        p["torso_deg"] = -6.0 if f == 0 else 2.0
        p["weapon_deg"] = -6.0 if f == 0 else 0.0
        p["scarf"] = [(-6, -1), (-14, 1), (-19, 4)]
    elif action == "fire_up":
        p["arm_mode"] = "rifle_up"
        p["recoil"] = 2.0 if f in (0, 1) else 0.0
        p["torso_deg"] = -8.0
        p["head_deg"] = -22.0
        p["scarf"] = [(-6, 0), (-12, 6), (-15, 11)]
    elif action == "fire_down":
        p["arm_mode"] = "rifle_down"
        p["recoil"] = 2.0 if f in (0, 1) else 0.0
        p["torso_deg"] = 14.0
        p["head_deg"] = 18.0
        p["f_thigh"], p["f_shin"], p["b_thigh"], p["b_shin"] = 32, -52, -20, -30
        p["scarf"] = [(-5, -2), (-12, -8), (-16, -12)]
    elif action == "hurt":
        p["arm_mode"] = "hurt"
        p["torso_deg"] = -26.0 if f < 2 else -12.0
        p["head_deg"] = -14.0
        p["py"] = 34.0 + (1.5 if f > 0 else 0.0)
        p["f_thigh"], p["f_shin"], p["b_thigh"], p["b_shin"] = 28, -32, -22, -16
        p["scarf"] = [(4, -2), (11, 2), (16, 7)]
        p["flash"] = (f == 0)
    elif action == "heal":
        p["arm_mode"] = "heal"
        p["py"] = 37.5
        p["torso_deg"] = 14.0
        p["head_deg"] = 10.0
        p["f_thigh"], p["f_shin"] = 48.0, -76.0
        p["b_thigh"], p["b_shin"] = -32.0, -68.0
        p["scarf"] = [(-5, 0), (-10, 5), (-13, 10 + (f % 2))]
        p["aura"] = "heal"
    elif action == "echo_release":
        p["arm_mode"] = "echo"
        p["py"] = 34.0 - (1.0 if f in (1, 2) else 0.0)
        p["torso_deg"] = -10.0
        p["head_deg"] = -14.0
        p["aura"] = "heal"
        p["scarf"] = [(-6, -2), (-14, -4), (-19, -1)]
    elif action == "rewind":
        p["torso_deg"] = -14.0
        p["head_deg"] = -6.0
        p["f_thigh"], p["f_shin"], p["b_thigh"], p["b_shin"] = -24, -28, 22, -24
        p["scarf"] = [(-5, -2), (-15, -6), (-22, -8)]
        p["aura"] = "rewind"
        p["ghost_tint"] = True
    elif action == "defeat":
        drop = min(f, 2)
        p["py"] = 37.0 + drop * 3.5
        p["torso_deg"] = -16.0 - drop * 16.0
        p["head_deg"] = 14.0
        p["arm_mode"] = "hurt"
        p["f_thigh"], p["f_shin"] = 54.0, -82.0
        p["b_thigh"], p["b_shin"] = -42.0, -78.0
        p["scarf"] = [(-6, 1), (-11, 6), (-15, 10)]

    return p


def render_aster_frame(action: str, f: int, n: int) -> Image.Image:
    im = Image.new("RGBA", (48, 56), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    p = frame_params(action, f, n)

    px, py = p["px"], p["py"]
    td = p["torso_deg"]

    # Spine anchor at mid-torso and shoulder
    shoulder_off = rot(0.0, -13.0, td)
    sh = (px + shoulder_off[0], py + shoulder_off[1])
    neck_off = rot(0.0, -15.5, td)
    neck = (px + neck_off[0], py + neck_off[1])

    # 1. Background thruster / rewind / heal auras
    if p["aura"] == "dash":
        thr = rot(-7.0, -8.0, td)
        tx, ty = px + thr[0], py + thr[1]
        d.polygon([(round(tx), round(ty - 4)), (round(tx - 15 - (f % 2) * 3), round(ty)), (round(tx), round(ty + 4))], fill=PAL["cyan"])
        d.polygon([(round(tx), round(ty - 2)), (round(tx - 9), round(ty)), (round(tx), round(ty + 2))], fill=PAL["cyan_hi"])
    elif p["aura"] == "jet":
        d.polygon([(round(sh[0] - 4), round(sh[1] + 4)), (round(sh[0] - 10), round(sh[1] + 18 + (f % 2) * 3)), (round(sh[0] + 1), round(sh[1] + 6))], fill=PAL["cyan"])
        d.polygon([(round(sh[0] - 3), round(sh[1] + 5)), (round(sh[0] - 7), round(sh[1] + 13)), (round(sh[0]), round(sh[1] + 6))], fill=PAL["cyan_hi"])
    elif p["aura"] == "burst":
        for k in (-1, 1):
            d.line([(round(px - 6), round(py + 6)), (round(px - 12), round(py + 9 + k * 4))], fill=PAL["cyan_hi"], width=1)
    elif p["aura"] in ("heal", "rewind"):
        rc = PAL["violet_hi"] if p["aura"] == "rewind" else PAL["cyan_hi"]
        rr = 14 + (f % 3) * 2
        d.arc((round(px - rr), round(py - 8 - rr), round(px + rr), round(py - 8 + rr)), 15, 160, fill=rc)
        d.arc((round(px - rr), round(py - 10 - rr), round(px + rr), round(py - 10 + rr)), 195, 345, fill=PAL["cyan"])

    # 2. Trailing crimson 3-link scarf tail behind backpack
    s0 = (neck[0] - 2, neck[1] + 2)
    s1 = (s0[0] + p["scarf"][0][0], s0[1] + p["scarf"][0][1])
    s2 = (s0[0] + p["scarf"][1][0], s0[1] + p["scarf"][1][1])
    s3 = (s0[0] + p["scarf"][2][0], s0[1] + p["scarf"][2][1])
    d.polygon([
        (round(s0[0]), round(s0[1] - 1)), (round(s1[0]), round(s1[1] - 2)),
        (round(s2[0]), round(s2[1] - 2)), (round(s3[0]), round(s3[1])),
        (round(s2[0]), round(s2[1] + 3)), (round(s1[0]), round(s1[1] + 3)),
        (round(s0[0]), round(s0[1] + 2)),
    ], fill=PAL["scarf_dk"])
    d.line([(round(s0[0]), round(s0[1])), (round(s1[0]), round(s1[1])), (round(s2[0]), round(s2[1]))], fill=PAL["scarf"], width=3)
    d.line([(round(s0[0]), round(s0[1] - 1)), (round(s1[0]), round(s1[1] - 1))], fill=PAL["scarf_hi"], width=1)

    # 3. Back (far) articulated leg (hip -> knee -> ankle + boot)
    def draw_leg(thigh_deg: float, shin_deg: float, is_front: bool) -> None:
        hip = (px + (1.0 if is_front else -1.5), py)
        tr = math.radians(thigh_deg)
        sr = math.radians(thigh_deg + shin_deg)
        knee = (hip[0] + math.sin(tr) * 8.0, hip[1] + math.cos(tr) * 8.0)
        ankle = (knee[0] + math.sin(sr) * 8.0, knee[1] + math.cos(sr) * 8.0)
        thigh_col = PAL["slate"] if is_front else PAL["shadow"]
        shin_col = PAL["steel_dk"] if is_front else PAL["slate_dk"]
        draw_seg(d, hip, knee, 4, thigh_col, outline=False)
        draw_seg(d, knee, ankle, 3, shin_col, outline=False)
        bx, by = round(ankle[0]), round(ankle[1])
        boot_col = PAL["wood"] if is_front else PAL["wood_dk"]
        d.rectangle((bx - 2, by - 2, bx + 4, by + 1), fill=boot_col)
        if is_front:
            d.rectangle((bx - 1, by - 4, bx + 2, by - 2), fill=PAL["steel"])
            d.line([(bx - 2, by + 1), (bx + 4, by + 1)], fill=PAL["steel_dk"])

    draw_leg(p["b_thigh"], p["b_shin"], is_front=False)

    # 4. Compact Aether pack strapped behind shoulders
    pack_pivot = (px + rot(-5.0, -7.5, td)[0], py + rot(-5.0, -7.5, td)[1])
    draw_poly_rot(d, pack_pivot, td, [(-3, -6), (3, -6), (3, 6), (-3, 6)], PAL["bronze"])
    draw_poly_rot(d, pack_pivot, td, [(-2, -4), (1, -4), (1, 1), (-2, 1)], PAL["cyan_hi" if p["aura"] else "cyan"])
    draw_poly_rot(d, pack_pivot, td, [(-2, 2), (1, 2), (1, 4), (-2, 4)], PAL["gold_hi"])

    # 5. Near articulated leg
    draw_leg(p["f_thigh"], p["f_shin"], is_front=True)

    # 6. Articulated Armored Coat Torso & Sash
    coat_fill = PAL["white"] if p["flash"] else PAL["slate"]
    draw_poly_rot(d, (px, py), td, [(-4.5, -15), (4.5, -15), (5.5, 1), (-4.5, 1)], coat_fill)
    draw_poly_rot(d, (px, py), td, [(-2.5, -14), (3.5, -14), (4.0, -3), (-2.0, -3)], PAL["steel"])
    # Cross leather strap & gold buckle belt
    draw_poly_rot(d, (px, py), td, [(-3, -13), (-1, -13), (4, -4), (2, -4)], PAL["bronze"])
    draw_poly_rot(d, (px, py), td, [(-4.5, -2), (5, -2), (5, 0.5), (-4.5, 0.5)], PAL["bronze_dk"])
    draw_poly_rot(d, (px, py), td, [(0, -2), (2.5, -2), (2.5, 0.5), (0, 0.5)], PAL["gold_hi"])

    # Neck scarf wrap
    draw_poly_rot(d, neck, td * 0.5, [(-5, -1), (5, -1), (4, 3), (-5, 3)], PAL["scarf"])
    draw_poly_rot(d, neck, td * 0.5, [(-4, -1), (4, -1), (3, 0.5), (-4, 0.5)], PAL["scarf_hi"])

    # 7. Head & sculpted chestnut hair
    hx_center = (neck[0] + 0.5, neck[1] - 5.0)
    hdeg = td * 0.35 + p["head_deg"]
    draw_poly_rot(d, hx_center, hdeg, [(-4, -4), (4.5, -4), (5, 2.5), (1, 4.5), (-4, 3)], PAL["skin"])
    draw_poly_rot(d, hx_center, hdeg, [(1, -3), (4, -3), (4.5, 1.5), (1, 2.5)], PAL["skin_hi"])
    # Crisp expressive eye
    ex, ey = hx_center[0] + rot(2.5, -0.5, hdeg)[0], hx_center[1] + rot(2.5, -0.5, hdeg)[1]
    if p["blink"]:
        d.line([(round(ex - 1), round(ey + 1)), (round(ex + 1), round(ey + 1))], fill=PAL["ink"])
    else:
        d.rectangle((round(ex), round(ey), round(ex + 1), round(ey + 1)), fill=PAL["ink"])
        d.point((round(ex + 1), round(ey)), fill=PAL["cyan_hi"])
    # Sculpted windswept hair silhouette
    draw_poly_rot(d, hx_center, hdeg, [
        (-6.5, -1), (-7.5, -4.5), (-4.5, -6), (-3.0, -9.0),
        (1.0, -7.0), (4.0, -8.5), (6.5, -5.0), (7.5, -2.5),
        (3.0, -2.5), (-1.5, -1.0), (-4.5, 2.0),
    ], PAL["hair"])
    draw_poly_rot(d, hx_center, hdeg, [(-4, -5), (1, -5.5), (4.5, -4), (2, -3.5), (-3, -3.5)], PAL["hair_hi"])

    # 8. Silver shoulder pauldron & glowing cyan core
    draw_poly_rot(d, sh, td, [(-4.5, -2), (2.5, -2), (3, 3.5), (-4, 3.5)], PAL["steel"])
    core_col = PAL["cyan_hi"] if (p["aura"] or action in ("blade", "pogo")) else PAL["cyan"]
    draw_poly_rot(d, sh, td, [(-2, -1), (0.5, -1), (0.5, 1.5), (-2, 1.5)], core_col)

    # 9. Pose-specific arm, weapon, blade crescent & muzzle flare
    arm_orig = (sh[0] + 1.0, sh[1] + 2.0)
    mode = p["arm_mode"]

    if mode == "blade":
        wrad = math.radians(p["weapon_deg"])
        hand = (arm_orig[0] + math.cos(wrad) * 6.0, arm_orig[1] + math.sin(wrad) * 6.0)
        tip = (hand[0] + math.cos(wrad) * 14.0, hand[1] + math.sin(wrad) * 14.0)
        draw_seg(d, arm_orig, hand, 3, PAL["steel"], outline=False)
        # Blade core + hilt crossguard
        perp = (-math.sin(wrad), math.cos(wrad))
        d.line([
            (round(hand[0] - perp[0] * 3), round(hand[1] - perp[1] * 3)),
            (round(hand[0] + perp[0] * 3), round(hand[1] + perp[1] * 3)),
        ], fill=PAL["gold"], width=2)
        draw_seg(d, hand, tip, 3 if f in (2, 3) else 2, PAL["cyan_hi"] if f in (2, 3) else PAL["steel_hi"], outline=False)
        # Baked pixel crescent smear on active swing frames (2 & 3)
        if f in (1, 2, 3):
            sweep_r = 19.0
            a_deg = p["weapon_deg"]
            arc_box = (
                round(arm_orig[0] - sweep_r), round(arm_orig[1] - sweep_r),
                round(arm_orig[0] + sweep_r), round(arm_orig[1] + sweep_r),
            )
            span_s = a_deg - (42.0 if f == 2 else 28.0)
            span_e = a_deg + (16.0 if f == 2 else 24.0)
            d.arc(arc_box, span_s, span_e, fill=PAL["cyan"], width=3)
            d.arc((arc_box[0] + 1, arc_box[1] + 1, arc_box[2] - 1, arc_box[3] - 1), span_s + 8, span_e, fill=PAL["cyan_hi"], width=2)
    elif mode == "rifle_up":
        ry = p["recoil"]
        draw_seg(d, arm_orig, (arm_orig[0] + 2, arm_orig[1] - 5 + ry), 3, PAL["steel"], outline=False)
        gx, gy = round(arm_orig[0] + 1), round(arm_orig[1] - 16 + ry)
        d.rectangle((gx, gy, gx + 3, gy + 12), fill=PAL["steel_hi"])
        d.rectangle((gx, gy + 8, gx + 3, gy + 12), fill=PAL["wood"])
        d.point((gx + 1, gy + 3), fill=PAL["cyan_hi"])
        if f in (0, 1):
            d.polygon([(gx + 1, gy - 6), (gx - 2, gy - 1), (gx + 5, gy - 1)], fill=PAL["cyan_hi"])
    elif mode == "rifle_down":
        ry = -p["recoil"]
        draw_seg(d, arm_orig, (arm_orig[0] + 2, arm_orig[1] + 5 + ry), 3, PAL["steel"], outline=False)
        gx, gy = round(arm_orig[0] + 1), round(arm_orig[1] + 4 + ry)
        d.rectangle((gx, gy, gx + 3, gy + 12), fill=PAL["steel_hi"])
        d.rectangle((gx, gy, gx + 3, gy + 4), fill=PAL["wood"])
        d.point((gx + 1, gy + 9), fill=PAL["cyan_hi"])
        if f in (0, 1):
            d.polygon([(gx + 1, gy + 18), (gx - 2, gy + 13), (gx + 5, gy + 13)], fill=PAL["cyan_hi"])
    elif mode == "wall":
        # Upper hand braced high against wall face, knees bent
        draw_seg(d, arm_orig, (arm_orig[0] + 6, arm_orig[1] - 8), 3, PAL["steel"], outline=False)
        if f % 2 == 0:
            d.point((round(arm_orig[0] + 7), round(arm_orig[1] - 9)), fill=PAL["gold_hi"])
    elif mode == "reach":
        draw_seg(d, arm_orig, (arm_orig[0] + 7, arm_orig[1] - 7), 3, PAL["steel"], outline=False)
    elif mode == "heal":
        draw_seg(d, arm_orig, (arm_orig[0] + 5, arm_orig[1] + 2), 3, PAL["steel"], outline=False)
        orb_r = 2 + (f % 2)
        ocx, ocy = round(arm_orig[0] + 7), round(arm_orig[1] - 2)
        d.ellipse((ocx - orb_r, ocy - orb_r, ocx + orb_r, ocy + orb_r), fill=PAL["cyan_hi"])
    elif mode == "echo":
        draw_seg(d, arm_orig, (arm_orig[0] + 6, arm_orig[1] - 9), 3, PAL["steel"], outline=False)
        d.ellipse((round(arm_orig[0] + 4), round(arm_orig[1] - 14), round(arm_orig[0] + 10), round(arm_orig[1] - 8)), fill=PAL["cyan_hi"])
    elif mode == "hurt":
        draw_seg(d, arm_orig, (arm_orig[0] + 4, arm_orig[1] - 6), 3, PAL["steel"], outline=False)
    else:
        # Crisp aimed Pulse Carbine rifle
        wr = math.radians(p["weapon_deg"])
        hand = (arm_orig[0] + math.cos(wr) * (5.0 - p["recoil"]), arm_orig[1] + math.sin(wr) * 5.0)
        draw_seg(d, arm_orig, hand, 3, PAL["steel"], outline=False)
        rx = hand[0] - math.cos(wr) * p["recoil"]
        ry = hand[1] - math.sin(wr) * p["recoil"]
        draw_poly_rot(d, (rx, ry), p["weapon_deg"], [(0, -2), (12, -2), (12, 1), (0, 1)], PAL["steel_hi"])
        draw_poly_rot(d, (rx, ry), p["weapon_deg"], [(1, 1), (6, 1), (6, 2.5), (1, 2.5)], PAL["wood"])
        glow_pt = (rx + math.cos(wr) * 8.0, ry + math.sin(wr) * 8.0)
        d.rectangle((round(glow_pt[0] - 1), round(glow_pt[1] - 1), round(glow_pt[0] + 1), round(glow_pt[1])), fill=PAL["cyan_hi"])
        if action == "fire" and f in (0, 1):
            mx = rx + math.cos(wr) * 14.0
            my = ry + math.sin(wr) * 14.0
            d.polygon([(round(mx + 5), round(my)), (round(mx - 1), round(my - 3)), (round(mx - 1), round(my + 3))], fill=PAL["cyan_hi"])

    # Clean pixel silhouette outline (skip smearing semi-transparent aura edges)
    outlined = add_pixel_outline(im, PAL["violet_dk"] if p["ghost_tint"] else PAL["ink"])
    if p["aura"] == "wall_sparks":
        od = ImageDraw.Draw(outlined)
        od.point((33, 24 + (f % 3)), fill=PAL["gold_hi"])
        od.point((34, 28 + (f % 2)), fill=PAL["cyan_hi"])
    return outlined


def build_all() -> None:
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
        ("ledge_mantle", 3),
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
    rows: list[tuple[str, Image.Image]] = []
    max_w = 0
    for name, count in specs:
        strip = Image.new("RGBA", (48 * count, 56), (0, 0, 0, 0))
        for f in range(count):
            frame = render_aster_frame(name, f, count)
            strip.paste(frame, (f * 48, 0))
        strip.save(OUT / f"aster_{name}.png")
        rows.append((name, strip))
        max_w = max(max_w, strip.width)

    sheet = Image.new("RGBA", (max_w + 130, len(rows) * 60 + 16), (20, 28, 40, 255))
    sd = ImageDraw.Draw(sheet)
    for idx, (name, strip) in enumerate(rows):
        y = 8 + idx * 60
        sd.text((8, y + 20), name, fill=(180, 224, 220, 255))
        sheet.paste(strip, (124, y), strip)
    sheet.save(PRE / "aster_sheet_v2.png")
    print(f"ASTER_ART_BUILT clips={len(specs)} sheet=art/previews/aster_sheet_v2.png")


if __name__ == "__main__":
    build_all()
