"""Phase VII-A Revision 2: Three Distinct Aster Design Alternatives & P0 Animation Benchmark.

Guided cleanly by Concept art/Aster.png (`1:3.5` Expedition Ranger silhouette:
~40px agile proportions inside 48x56 frames, tall boots/greaves, compact tapered head,
2-tail fluttering scarf, cyan core pauldron & Echo Collector pack).

Outputs:
1. `art/previews/aster_design_alternatives.png`:
   Three distinct side-view silhouettes (Variant A Expedition Strider, Variant B Field
   Marksman, Variant C Cloaked Relic Seeker) shown at 1x native scale, 4x inspection
   scale, pure silhouette shadow, equipment cutouts (carbine, blade, Echo pack), & palettes.
2. Provisional P0 Benchmark runtime strips (`idle`, `run`, `jump`, `fall`, `wall_slide`,
   `wall_jump`, `ledge_hang`, `ledge_mantle`, `dodge`, `blade`, `blade_down`, `pogo`, `fire`)
   plus `art/previews/aster_p0_benchmark_sheet.png` (3x zoomed review sheet).

Run: python tools/build_aster_alternatives.py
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

INK = (16, 20, 30, 255)

VARIANTS = {
    "A_strider": {
        "title": "A: Expedition Strider (Provisional)",
        "coat_dk": (44, 54, 68, 255),
        "coat": (72, 88, 108, 255),
        "coat_hi": (124, 146, 166, 255),
        "leather": (118, 72, 46, 255),
        "leather_dk": (70, 42, 28, 255),
        "scarf_dk": (116, 28, 40, 255),
        "scarf": (192, 48, 60, 255),
        "scarf_hi": (236, 98, 96, 255),
        "pants": (40, 48, 66, 255),
        "boot": (92, 60, 44, 255),
        "boot_hi": (146, 158, 168, 255),
        "skin": (224, 174, 134, 255),
        "skin_hi": (246, 206, 170, 255),
        "hair": (76, 48, 38, 255),
        "hair_hi": (118, 78, 62, 255),
        "glow": (78, 214, 212, 255),
        "glow_hi": (186, 252, 242, 255),
        "gold": (218, 168, 78, 255),
    },
    "B_marksman": {
        "title": "B: Field Marksman",
        "coat_dk": (38, 60, 68, 255),
        "coat": (62, 96, 104, 255),
        "coat_hi": (108, 152, 160, 255),
        "leather": (136, 94, 52, 255),
        "leather_dk": (82, 54, 30, 255),
        "scarf_dk": (128, 44, 28, 255),
        "scarf": (208, 78, 44, 255),
        "scarf_hi": (244, 136, 78, 255),
        "pants": (34, 42, 54, 255),
        "boot": (74, 52, 42, 255),
        "boot_hi": (182, 162, 118, 255),
        "skin": (224, 174, 134, 255),
        "skin_hi": (246, 206, 170, 255),
        "hair": (68, 44, 34, 255),
        "hair_hi": (112, 74, 56, 255),
        "glow": (68, 200, 232, 255),
        "glow_hi": (190, 244, 255, 255),
        "gold": (232, 184, 86, 255),
    },
    "C_seeker": {
        "title": "C: Cloaked Relic Seeker",
        "coat_dk": (34, 36, 56, 255),
        "coat": (54, 58, 88, 255),
        "coat_hi": (102, 108, 146, 255),
        "leather": (96, 58, 44, 255),
        "leather_dk": (56, 34, 28, 255),
        "scarf_dk": (98, 26, 58, 255),
        "scarf": (176, 44, 88, 255),
        "scarf_hi": (228, 92, 128, 255),
        "pants": (32, 34, 48, 255),
        "boot": (68, 60, 74, 255),
        "boot_hi": (162, 172, 192, 255),
        "skin": (224, 174, 134, 255),
        "skin_hi": (246, 206, 170, 255),
        "hair": (54, 36, 34, 255),
        "hair_hi": (94, 64, 56, 255),
        "glow": (122, 196, 246, 255),
        "glow_hi": (214, 246, 255, 255),
        "gold": (238, 194, 98, 255),
    },
}


def rot(px: float, py: float, deg: float) -> tuple[float, float]:
    r = math.radians(deg)
    c, s = math.cos(r), math.sin(r)
    return (px * c - py * s, px * s + py * c)


def poly_rot(d: ImageDraw.ImageDraw, pivot: tuple[float, float], deg: float, pts: list[tuple[float, float]], fill) -> None:
    d.polygon([(round(pivot[0] + rot(x, y, deg)[0]), round(pivot[1] + rot(x, y, deg)[1])) for x, y in pts], fill=fill)


def line_aa0(d: ImageDraw.ImageDraw, p0: tuple[float, float], p1: tuple[float, float], w: int, fill) -> None:
    d.line([(round(p0[0]), round(p0[1])), (round(p1[0]), round(p1[1]))], fill=fill, width=w)


def outline_1px(im: Image.Image) -> Image.Image:
    w, h = im.size
    src = im.load()
    out = im.copy()
    dst = out.load()
    for y in range(h):
        for x in range(w):
            if src[x, y][3] == 0:
                for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                    if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] > 205:
                        dst[x, y] = INK
                        break
    return out


def p0_pose(action: str, f: int, n: int) -> dict:
    # Tall agile 1:3.5 proportions: pelvis at y=33 (ground floor y=52 => 19px legs/boots, 12px torso, 8px head!)
    t = f / max(1, n)
    p = {
        "px": 22.0, "py": 33.0,
        "torso_deg": 4.0, "head_deg": 0.0, "blink": False,
        "f_thigh": 8.0, "f_shin": -6.0,
        "b_thigh": -10.0, "b_shin": -10.0,
        "arm": "rifle", "wdeg": 4.0, "recoil": 0.0,
        "tail1": [(-4, 1), (-11, 5), (-16, 11)],
        "tail2": [(-3, 2), (-9, 8), (-13, 15)],
        "fx": None, "flash": False,
    }
    if action == "idle":
        b = 1.0 if f in (1, 2) else 0.0
        w = math.sin(t * math.tau)
        p["py"] = 33.0 + b
        p["torso_deg"] = 3.0 + w * 1.5
        p["blink"] = (f == 2)
        p["wdeg"] = 6.0 + w * 2.0
        p["tail1"] = [(-4, 1), (-12, 4 + w * 1.5), (-18, 9 + w * 2.0)]
        p["tail2"] = [(-3, 2), (-9, 7 + w), (-14, 13 + w * 1.5)]
    elif action == "run":
        cyc = [
            (22, 32.5, 22,  38, -10, -30, -34, [(-5, -1), (-15, 0), (-22, 2)], [(-4, 1), (-13, 3), (-19, 6)]),
            (23, 34.5, 26,  16,  -8, -10, -38, [(-5, -1), (-15, 1), (-23, 0)], [(-4, 1), (-13, 4), (-20, 4)]),
            (23, 33.0, 24, -10, -14,  18, -26, [(-5, -2), (-15, -1), (-22, 1)], [(-4, 0), (-12, 3), (-19, 5)]),
            (22, 31.0, 18, -32, -36,  42,  -8, [(-5, -2), (-14, 1), (-20, 4)], [(-4, 0), (-12, 4), (-17, 8)]),
            (22, 32.5, 22, -30, -34,  38, -10, [(-5, -1), (-15, 1), (-22, 2)], [(-4, 1), (-13, 2), (-19, 6)]),
            (23, 34.5, 26, -10, -38,  16,  -8, [(-5, -1), (-15, 0), (-22, 1)], [(-4, 1), (-13, 3), (-20, 4)]),
            (23, 33.0, 24,  18, -26, -10, -14, [(-5, -2), (-14, 1), (-21, 0)], [(-4, 0), (-12, 4), (-18, 5)]),
            (22, 31.0, 18,  42,  -8, -32, -36, [(-5, -2), (-14, 0), (-20, 3)], [(-4, 0), (-12, 3), (-17, 7)]),
        ]
        c = cyc[f % len(cyc)]
        p["px"], p["py"], p["torso_deg"] = c[0], c[1], c[2]
        p["head_deg"] = -7.0
        p["f_thigh"], p["f_shin"], p["b_thigh"], p["b_shin"] = c[3], c[4], c[5], c[6]
        p["tail1"], p["tail2"] = c[7], c[8]
        p["wdeg"] = 14.0 + math.sin(t * math.tau) * 5.0
    elif action == "jump":
        seq = [
            (36.0, 10, 30, -48, -16, -34, [(-4, 1), (-12, 4), (-17, 9)]),
            (29.5, 14, 48, -74, -28, -16, [(-4, 0), (-11, 7), (-15, 14)]),
            (28.0,  8, 36, -62, -22, -26, [(-4, 0), (-11, 8), (-14, 15)]),
            (29.5,  3, 24, -44, -18, -32, [(-4, -1), (-11, 6), (-15, 12)]),
        ]
        s = seq[f % len(seq)]
        p["py"], p["torso_deg"], p["f_thigh"], p["f_shin"], p["b_thigh"], p["b_shin"], p["tail1"] = s
        p["tail2"] = [(-3, 2), (-9, s[6][1][1] + 2), (-12, s[6][2][1] + 3)]
    elif action == "fall":
        w = (f % 3) * 2
        p["py"] = 31.0 + (f % 2)
        p["torso_deg"] = -8.0
        p["head_deg"] = 6.0
        p["f_thigh"], p["f_shin"] = 24.0, -32.0
        p["b_thigh"], p["b_shin"] = -28.0, -18.0
        p["wdeg"] = 18.0
        p["tail1"] = [(-4, -3), (-11, -12 - w), (-15, -18 - w)]
        p["tail2"] = [(-3, -2), (-8, -9 - w), (-11, -15 - w)]
    elif action == "wall_slide":
        p["px"] = 24.0
        p["py"] = 32.0 + (f % 2)
        p["torso_deg"] = -12.0
        p["head_deg"] = -6.0
        p["arm"] = "wall"
        p["f_thigh"], p["f_shin"] = 48.0, -82.0
        p["b_thigh"], p["b_shin"] = -12.0, -36.0
        p["tail1"] = [(-4, -2), (-11, -11 - (f % 2) * 2), (-16, -16)]
        p["tail2"] = [(-3, -1), (-8, -8), (-13, -13)]
        p["fx"] = "wall_sparks"
    elif action == "wall_jump":
        p["py"] = 29.0
        p["torso_deg"] = 24.0
        p["head_deg"] = -8.0
        p["f_thigh"], p["f_shin"] = 50.0, -72.0
        p["b_thigh"], p["b_shin"] = -42.0, -4.0
        p["tail1"] = [(-5, 0), (-14, 7), (-20, 12)]
        p["tail2"] = [(-4, 2), (-11, 10), (-16, 15)]
        p["fx"] = "burst"
    elif action == "ledge_hang":
        bob = f % 2
        p["px"] = 24.0
        p["py"] = 38.0 + bob
        p["torso_deg"] = 6.0
        p["head_deg"] = -10.0
        p["arm"] = "hang"
        p["f_thigh"], p["f_shin"] = 22.0, -36.0
        p["b_thigh"], p["b_shin"] = -8.0, -18.0
        p["tail1"] = [(-4, 0), (-10, 6 + bob), (-14, 13 + bob)]
        p["tail2"] = [(-3, 2), (-7, 9 + bob), (-10, 16 + bob)]
    elif action == "ledge_mantle":
        if f == 0:
            p["px"], p["py"], p["torso_deg"], p["arm"] = 23.0, 36.0, 24.0, "hang"
            p["f_thigh"], p["f_shin"], p["b_thigh"], p["b_shin"] = 60, -76, -18, -22
        elif f == 1:
            p["px"], p["py"], p["torso_deg"], p["arm"] = 24.0, 32.0, 28.0, "hang"
            p["f_thigh"], p["f_shin"], p["b_thigh"], p["b_shin"] = 44, -52, -12, -16
        else:
            p["px"], p["py"], p["torso_deg"], p["arm"] = 22.0, 33.0, 8.0, "rifle"
            p["f_thigh"], p["f_shin"], p["b_thigh"], p["b_shin"] = 18, -22, -12, -14
    elif action == "dodge":
        p["px"] = 26.0
        p["py"] = 35.0
        p["torso_deg"] = 46.0
        p["head_deg"] = -28.0
        p["f_thigh"], p["f_shin"] = 46.0, -86.0
        p["b_thigh"], p["b_shin"] = -66.0, -10.0
        p["wdeg"] = 4.0
        p["tail1"] = [(-6, -1), (-16, -2 + (f % 2)), (-25, -1 - (f % 2))]
        p["tail2"] = [(-5, 1), (-14, 2), (-22, 3)]
        p["fx"] = "dash"
    elif action in ("blade", "blade_down", "pogo"):
        p["arm"] = "blade"
        if action == "blade":
            if f == 0:
                p["px"], p["py"], p["torso_deg"], p["wdeg"] = 21.0, 34.0, -18.0, -145.0
                p["f_thigh"], p["f_shin"], p["b_thigh"], p["b_shin"] = 14, -22, -26, -12
            elif f == 1:
                p["px"], p["py"], p["torso_deg"], p["wdeg"] = 20.0, 33.5, 10.0, -60.0
                p["f_thigh"], p["f_shin"], p["b_thigh"], p["b_shin"] = 30, -32, -32, -8
            elif f in (2, 3):
                p["px"], p["py"], p["torso_deg"], p["wdeg"] = 20.0, 34.0, 26.0, 6.0 if f == 2 else 24.0
                p["f_thigh"], p["f_shin"], p["b_thigh"], p["b_shin"] = 38, -36, -40, -6
            else:
                p["px"], p["py"], p["torso_deg"], p["wdeg"] = 21.0, 33.5, 10.0, 42.0 if f == 4 else 14.0
                p["f_thigh"], p["f_shin"], p["b_thigh"], p["b_shin"] = 18, -16, -18, -12
        else:
            ang_seq = [20.0, 60.0, 92.0, 114.0, 95.0, 75.0]
            p["py"] = 29.0 if action == "pogo" else 31.0
            p["torso_deg"] = 18.0
            p["head_deg"] = 12.0
            p["wdeg"] = ang_seq[f % len(ang_seq)]
            p["f_thigh"], p["f_shin"], p["b_thigh"], p["b_shin"] = 48, -76, -18, -42
            if action == "pogo":
                p["fx"] = "burst"
    elif action == "fire":
        p["recoil"] = 2.5 if f in (0, 1) else 0.5
        p["torso_deg"] = -6.0 if f == 0 else 2.0
        p["wdeg"] = -6.0 if f == 0 else 0.0
        p["tail1"] = [(-5, -1), (-13, 2), (-18, 5)]
    return p


def render_aster_variant(variant_key: str, action: str, f: int, n: int, silhouette_only: bool = False) -> Image.Image:
    v = VARIANTS[variant_key]
    im = Image.new("RGBA", (48, 56), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    p = p0_pose(action, f, n)
    px, py = p["px"], p["py"]
    td = p["torso_deg"]

    sh_off = rot(0.0, -12.5, td)
    sh = (px + sh_off[0], py + sh_off[1])
    nk_off = rot(0.0, -14.5, td)
    neck = (px + nk_off[0], py + nk_off[1])

    # Thrusters behind figure
    if p["fx"] == "dash" and not silhouette_only:
        thr = rot(-6.0, -7.0, td)
        tx, ty = px + thr[0], py + thr[1]
        d.polygon([(round(tx), round(ty - 4)), (round(tx - 15 - (f % 2) * 3), round(ty)), (round(tx), round(ty + 4))], fill=v["glow"])
        d.polygon([(round(tx), round(ty - 2)), (round(tx - 9), round(ty)), (round(tx), round(ty + 2))], fill=v["glow_hi"])
    elif p["fx"] == "burst" and not silhouette_only:
        for k in (-1, 1):
            d.line([(round(px - 6), round(py + 6)), (round(px - 12), round(py + 9 + k * 4))], fill=v["glow_hi"], width=1)

    # 1. Flowing 2-tail crimson scarf behind torso
    def draw_tail(pts_rel, width_mid: int, col_body, col_hi) -> None:
        s0 = (neck[0] - 2, neck[1] + 1)
        s1 = (s0[0] + pts_rel[0][0], s0[1] + pts_rel[0][1])
        s2 = (s0[0] + pts_rel[1][0], s0[1] + pts_rel[1][1])
        s3 = (s0[0] + pts_rel[2][0], s0[1] + pts_rel[2][1])
        line_aa0(d, s0, s1, width_mid, v["scarf_dk"])
        line_aa0(d, s1, s2, width_mid, col_body)
        line_aa0(d, s2, s3, max(1, width_mid - 1), col_body)
        if col_hi != None:
            line_aa0(d, s0, s1, 1, col_hi)

    draw_tail(p["tail2"], 2, v["scarf_dk"], None)
    draw_tail(p["tail1"], 3, v["scarf"], v["scarf_hi"])

    # 2. Sleek 2-bone legs (9.5px thigh + 9.5px shin = tall agile 19px legs!)
    def draw_leg(t_deg: float, s_deg: float, front: bool) -> None:
        hip = (px + (1.0 if front else -1.5), py)
        tr = math.radians(t_deg)
        sr = math.radians(t_deg + s_deg)
        knee = (hip[0] + math.sin(tr) * 9.5, hip[1] + math.cos(tr) * 9.5)
        ankle = (knee[0] + math.sin(sr) * 9.5, knee[1] + math.cos(sr) * 9.5)
        line_aa0(d, hip, knee, 3, v["pants"] if front else v["coat_dk"])
        line_aa0(d, knee, ankle, 3 if front else 2, v["coat_dk"] if not front else v["boot"])
        bx, by = round(ankle[0]), round(ankle[1])
        d.rectangle((bx - 2, by - 1, bx + 4, by + 1), fill=v["boot"] if front else v["leather_dk"])
        if front:
            d.rectangle((bx - 1, by - 4, bx + 2, by - 2), fill=v["boot_hi"])

    draw_leg(p["b_thigh"], p["b_shin"], False)

    # 3. Variant-specific Echo Pack & Silhouette Cloak
    pack_p = (px + rot(-5.0, -7.0, td)[0], py + rot(-5.0, -7.0, td)[1])
    if variant_key == "C_seeker":
        # Cloaked Relic Seeker long flowing coat-tail flap
        poly_rot(d, (px, py), td, [(-5.5, -2), (-2, -2), (-4, 8), (-8, 7)], v["coat_dk"])
    poly_rot(d, pack_p, td, [(-2.5, -5), (2.5, -5), (2.5, 5), (-2.5, 5)], v["leather"])
    poly_rot(d, pack_p, td, [(-1.5, -4), (1, -4), (1, 1), (-1.5, 1)], v["glow_hi"])
    poly_rot(d, pack_p, td, [(-1.5, 2), (1, 2), (1, 4), (-1.5, 4)], v["gold"])

    draw_leg(p["f_thigh"], p["f_shin"], True)

    # 4. Slim tapered Explorer Jacket + Cross Strap + Variant Accent
    poly_rot(d, (px, py), td, [(-3.8, -14), (3.8, -14), (4.5, 1), (-3.8, 1)], v["coat"])
    poly_rot(d, (px, py), td, [(-2.0, -13), (3.2, -13), (3.5, -3), (-1.5, -3)], v["coat_hi"])
    poly_rot(d, (px, py), td, [(-2.5, -12), (-0.8, -12), (3.2, -3), (1.5, -3)], v["leather"])
    poly_rot(d, (px, py), td, [(-3.8, -2), (4.2, -2), (4.2, 0.5), (-3.8, 0.5)], v["leather_dk"])
    poly_rot(d, (px, py), td, [(0, -2), (2.2, -2), (2.2, 0.5), (0, 0.5)], v["gold"])
    if variant_key == "C_seeker":
        # Hooded high mantle collar behind neck
        poly_rot(d, neck, td * 0.5, [(-5, -4), (-1, -5), (-2, 3), (-5, 3)], v["scarf"])

    # High scarf collar
    poly_rot(d, neck, td * 0.5, [(-4.2, -1), (4.5, -1), (3.8, 2.8), (-4.2, 2.8)], v["scarf"])
    poly_rot(d, neck, td * 0.5, [(-3.2, -1), (3.6, -1), (2.8, 0.5), (-3.2, 0.5)], v["scarf_hi"])

    # 5. Compact 8x8 Head + Swept Shaggy Hair (true 1:3.5 ranger proportions)
    hc = (neck[0] + 0.5, neck[1] - 4.2)
    hdeg = td * 0.3 + p["head_deg"]
    poly_rot(d, hc, hdeg, [(-3.2, -3.5), (3.8, -3.5), (4.2, 2.0), (0.8, 3.8), (-3.2, 2.4)], v["skin"])
    poly_rot(d, hc, hdeg, [(0.8, -2.5), (3.4, -2.5), (3.8, 1.2), (0.8, 2.0)], v["skin_hi"])
    ex, ey = hc[0] + rot(2.2, -0.4, hdeg)[0], hc[1] + rot(2.2, -0.4, hdeg)[1]
    if p["blink"]:
        d.line([(round(ex - 1), round(ey + 1)), (round(ex + 1), round(ey + 1))], fill=INK)
    else:
        d.rectangle((round(ex), round(ey), round(ex + 1), round(ey + 1)), fill=INK)
        d.point((round(ex + 1), round(ey)), fill=v["glow_hi"])
    poly_rot(d, hc, hdeg, [
        (-5.2, -0.5), (-6.4, -4.0), (-3.8, -5.2), (-2.2, -7.8),
        (1.0, -6.0), (3.5, -7.2), (5.4, -4.2), (6.0, -2.0),
        (2.4, -2.0), (-1.2, -0.8), (-3.8, 1.8),
    ], v["hair"])
    poly_rot(d, hc, hdeg, [(-3.2, -4.2), (1.0, -4.8), (3.6, -3.4), (1.5, -2.8), (-2.5, -2.8)], v["hair_hi"])
    if variant_key == "B_marksman":
        # Ranger brass brow goggles on forehead
        poly_rot(d, hc, hdeg, [(-2.5, -4.2), (3.5, -4.2), (3.5, -2.2), (-2.5, -2.2)], v["leather"])
        poly_rot(d, hc, hdeg, [(0.5, -3.8), (2.8, -3.8), (2.8, -2.6), (0.5, -2.6)], v["glow_hi"])

    # 6. Shoulder Pauldron + Radiant Crystal Core
    prad = 3.6 if variant_key != "C_seeker" else 4.2
    poly_rot(d, sh, td, [(-prad, -1.8), (2.4, -1.8), (2.6, 3.0), (-prad + 0.5, 3.0)], v["coat_hi"])
    poly_rot(d, sh, td, [(-1.8, -0.8), (0.6, -0.8), (0.6, 1.4), (-1.8, 1.4)], v["glow_hi"])

    # 7. Arm + Weapons
    arm_orig = (sh[0] + 0.8, sh[1] + 1.8)
    mode = p["arm"]
    if mode == "blade":
        wrad = math.radians(p["wdeg"])
        hand = (arm_orig[0] + math.cos(wrad) * 5.8, arm_orig[1] + math.sin(wrad) * 5.8)
        tip = (hand[0] + math.cos(wrad) * 14.0, hand[1] + math.sin(wrad) * 14.0)
        line_aa0(d, arm_orig, hand, 3, v["coat_hi"])
        perp = (-math.sin(wrad), math.cos(wrad))
        d.line([(round(hand[0] - perp[0] * 3), round(hand[1] - perp[1] * 3)),
                (round(hand[0] + perp[0] * 3), round(hand[1] + perp[1] * 3))], fill=v["gold"], width=2)
        line_aa0(d, hand, tip, 3 if f in (2, 3) else 2, v["glow_hi"] if f in (2, 3) else v["boot_hi"])
        if f in (1, 2, 3):
            sr = 19.0
            box = (round(arm_orig[0] - sr), round(arm_orig[1] - sr), round(arm_orig[0] + sr), round(arm_orig[1] + sr))
            d.arc(box, p["wdeg"] - 42.0, p["wdeg"] + 18.0, fill=v["glow"], width=3)
            d.arc((box[0] + 1, box[1] + 1, box[2] - 1, box[3] - 1), p["wdeg"] - 32.0, p["wdeg"] + 20.0, fill=v["glow_hi"], width=2)
    elif mode in ("wall", "hang"):
        tx, ty = (arm_orig[0] + 6, arm_orig[1] - 8) if mode == "wall" else (arm_orig[0] + 5, arm_orig[1] - 10)
        line_aa0(d, arm_orig, (tx, ty), 3, v["coat_hi"])
        if mode == "hang":
            d.rectangle((round(tx - 1), round(ty - 1), round(tx + 2), round(ty + 1)), fill=v["gold"])
    else:
        wr = math.radians(p["wdeg"])
        hand = (arm_orig[0] + math.cos(wr) * (5.0 - p["recoil"]), arm_orig[1] + math.sin(wr) * 5.0)
        line_aa0(d, arm_orig, hand, 3, v["coat_hi"])
        rx = hand[0] - math.cos(wr) * p["recoil"]
        ry = hand[1] - math.sin(wr) * p["recoil"]
        g_len = 14 if variant_key == "B_marksman" else 12
        poly_rot(d, (rx, ry), p["wdeg"], [(0, -1.8), (g_len, -1.8), (g_len, 1.0), (0, 1.0)], v["boot_hi"])
        poly_rot(d, (rx, ry), p["wdeg"], [(1, 0.8), (6, 0.8), (6, 2.2), (1, 2.2)], v["leather"])
        gp = (rx + math.cos(wr) * 7.5, ry + math.sin(wr) * 7.5)
        d.rectangle((round(gp[0] - 1), round(gp[1] - 1), round(gp[0] + 1), round(gp[1])), fill=v["glow_hi"])
        if action == "fire" and f in (0, 1):
            mx = rx + math.cos(wr) * (g_len + 1.0)
            my = ry + math.sin(wr) * (g_len + 1.0)
            d.polygon([(round(mx + 6), round(my)), (round(mx), round(my - 3)), (round(mx), round(my + 3))], fill=v["glow_hi"])

    out = outline_1px(im)
    if p["fx"] == "wall_sparks" and not silhouette_only:
        od = ImageDraw.Draw(out)
        od.point((33, 22 + (f % 3)), fill=v["gold"])
        od.point((34, 26 + (f % 2)), fill=v["glow_hi"])
    if silhouette_only:
        pxd = out.load()
        for yy in range(out.height):
            for xx in range(out.width):
                if pxd[xx, yy][3] > 20:
                    pxd[xx, yy] = (20, 26, 36, 255)
    return out


def build_alternatives_sheet() -> None:
    keys = ["A_strider", "B_marksman", "C_seeker"]
    canvas = Image.new("RGBA", (780, 420), (18, 24, 34, 255))
    cd = ImageDraw.Draw(canvas)
    cd.text((16, 12), "ASTER DESIGN ALTERNATIVES (1x Gameplay Scale, 4x Inspection, Silhouette & Palette)", fill=(240, 220, 150, 255))

    for idx, vk in enumerate(keys):
        x0 = 16 + idx * 252
        v = VARIANTS[vk]
        cd.rectangle((x0, 38, x0 + 240, 404), fill=(26, 36, 50, 255), outline=(64, 108, 122, 255))
        cd.text((x0 + 10, 46), v["title"], fill=(154, 242, 226, 255))

        idle_1x = render_aster_variant(vk, "idle", 0, 4)
        run_1x = render_aster_variant(vk, "run", 3, 8)
        blade_1x = render_aster_variant(vk, "blade", 2, 6)
        sil_1x = render_aster_variant(vk, "idle", 0, 4, silhouette_only=True)

        # 4x Inspection hero
        zoom = idle_1x.resize((48 * 4, 56 * 4), Image.NEAREST)
        canvas.paste(zoom, (x0 + 22, 62), zoom)

        # 1x Normal Gameplay Scale row
        cd.text((x0 + 12, 294), "1x Scale:", fill=(180, 200, 212, 255))
        canvas.paste(idle_1x, (x0 + 68, 282), idle_1x)
        canvas.paste(run_1x, (x0 + 116, 282), run_1x)
        canvas.paste(blade_1x, (x0 + 164, 282), blade_1x)

        # Pure Silhouette read at bottom left + Palette swatches
        cd.text((x0 + 12, 348), "Silhouette:", fill=(180, 200, 212, 255))
        cd.rectangle((x0 + 74, 342, x0 + 124, 396), fill=(196, 212, 216, 255), outline=(64, 108, 122, 255))
        canvas.paste(sil_1x, (x0 + 76, 340), sil_1x)

        swatches = [v["coat"], v["coat_hi"], v["leather"], v["scarf"], v["scarf_hi"], v["glow"], v["gold"]]
        cd.text((x0 + 132, 348), "Palette:", fill=(180, 200, 212, 255))
        for si, col in enumerate(swatches):
            sx = x0 + 132 + si * 14
            cd.rectangle((sx, 366, sx + 11, 382), fill=col, outline=INK)

    canvas.save(PRE / "aster_design_alternatives.png")


def build_p0_benchmark() -> None:
    p0_specs = [
        ("idle", 4),
        ("run", 8),
        ("jump", 4),
        ("fall", 4),
        ("wall_slide", 3),
        ("wall_jump", 3),
        ("ledge_hang", 2),
        ("ledge_mantle", 3),
        ("dodge", 4),
        ("blade", 6),
        ("blade_down", 6),
        ("pogo", 4),
        ("fire", 4),
    ]
    rows = []
    max_w = 0
    for name, cnt in p0_specs:
        strip = Image.new("RGBA", (48 * cnt, 56), (0, 0, 0, 0))
        for f in range(cnt):
            strip.paste(render_aster_variant("A_strider", name, f, cnt), (f * 48, 0))
        strip.save(OUT / f"aster_{name}.png")
        rows.append((name, strip))
        max_w = max(max_w, strip.width)

    zoom = 2
    sheet = Image.new("RGBA", (180 + max_w * zoom, len(rows) * (56 * zoom + 10) + 32), (18, 24, 34, 255))
    sd = ImageDraw.Draw(sheet)
    sd.text((12, 8), "PROVISIONAL VARIANT A (EXPEDITION STRIDER) — P0 ANIMATION BENCHMARK (2x SCALE)", fill=(240, 220, 150, 255))
    for i, (name, strip) in enumerate(rows):
        y = 30 + i * (56 * zoom + 10)
        sd.text((12, y + 48), name, fill=(160, 232, 224, 255))
        zstrip = strip.resize((strip.width * zoom, strip.height * zoom), Image.NEAREST)
        sheet.paste(zstrip, (160, y), zstrip)
    sheet.save(PRE / "aster_p0_benchmark_sheet.png")
    print(f"ASTER_P0_BENCHMARK_BUILT clips={len(p0_specs)}")


if __name__ == "__main__":
    build_alternatives_sheet()
    build_p0_benchmark()
