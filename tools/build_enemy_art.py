"""Generate animated 48x48 x 12-frame pixel-art sprite sheets for all E01-E08 enemy
archetypes and V01-V04 variants in the locked Echoes of the Aether: Aster palette.

Frame layout (12 frames = 576x48):
  0-1: idle | 2-4: move | 5-6: tell | 7-8: attack | 9-10: recover | 11: hurt

Rebuild: python tools/build_enemy_art.py
"""
from pathlib import Path
from PIL import Image, ImageDraw
import math

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "art/runtime"
OUT.mkdir(parents=True, exist_ok=True)

P = dict(
    ink="#111b2a",
    dark="#1f2d3f",
    slate="#3f5468",
    steel="#667d8e",
    silver="#b8c6c4",
    bone="#e4ddc6",
    bronze="#8e6945",
    gold="#cfa858",
    amber="#eb9c44",
    red="#d95454",
    cyan="#56cdc4",
    glow="#aff5dc",
    emerald="#4e9e7e",
    moss="#6e9654",
    violet="#7248a8",
    magenta="#c25ee0",
    void="#211630",
)

W, H = 48, 48


def _make_sheet(draw_fn, filename: str) -> None:
    sheet = Image.new("RGBA", (W * 12, H))
    for f in range(12):
        im = Image.new("RGBA", (W, H))
        d = ImageDraw.Draw(im)
        phase = (
            "idle" if f < 2 else
            "move" if f < 5 else
            "tell" if f < 7 else
            "attack" if f < 9 else
            "recover" if f < 11 else
            "hurt"
        )
        sub = f if f < 2 else (f - 2 if f < 5 else (f - 5 if f < 7 else (f - 7 if f < 9 else (f - 9 if f < 11 else 0))))
        draw_fn(d, f, phase, sub)
        sheet.paste(im, (f * W, 0))
    sheet.save(OUT / filename)


def _stride(phase: str, sub: int) -> int:
    if phase == "move":
        return (-2, 0, 2)[sub]
    if phase == "attack":
        return 3
    if phase == "tell":
        return -2
    return 0


def draw_guard(d, f, phase, sub, metal_variant: bool) -> None:
    bob = 1 if (phase == "idle" and sub == 1) or (phase == "recover") else 0
    s = _stride(phase, sub)
    shell = P["steel"] if metal_variant else P["slate"]
    trim = P["gold"] if metal_variant else P["bronze"]
    if phase == "hurt":
        shell = P["bone"]
    core = P["glow"] if phase == "recover" else (P["amber"] if phase == "tell" else (P["red"] if metal_variant else P["cyan"]))
    arm_y = -6 if phase == "tell" else (4 if phase == "attack" else (3 if phase == "recover" else 0))

    # Legs
    for lx in (15 + s, 27 - s):
        d.rectangle((lx, 33 + bob, lx + 6, 44), fill=P["ink"])
        d.rectangle((lx + 1, 34 + bob, lx + 5, 43), fill=P["dark"])
    # Heavy chassis
    d.rectangle((12, 12 + bob, 36, 36 + bob), fill=P["ink"])
    d.rectangle((14, 14 + bob, 34, 34 + bob), fill=shell)
    d.rectangle((14, 14 + bob, 34, 18 + bob), fill=trim)
    if metal_variant:
        # Shield bastion left plate + rivets
        d.rectangle((7, 13 + bob + arm_y // 2, 15, 34 + bob + arm_y // 2), fill=P["ink"])
        d.rectangle((9, 15 + bob + arm_y // 2, 14, 32 + bob + arm_y // 2), fill=P["silver"])
        d.rectangle((10, 18 + bob + arm_y // 2, 13, 21 + bob + arm_y // 2), fill=P["gold"])
    # Gauntlet arms
    for sx in (-1, 1):
        ax = 7 if sx < 0 else 35
        if metal_variant and sx < 0:
            continue
        d.rectangle((ax, 18 + bob + arm_y, ax + 6, 33 + bob + arm_y), fill=P["ink"])
        d.rectangle((ax + 1, 19 + bob + arm_y, ax + 5, 31 + bob + arm_y), fill=trim)
    # Visor slit + chest core
    d.rectangle((16, 19 + bob, 32, 23 + bob), fill=P["ink"])
    d.rectangle((18, 20 + bob, 30, 22 + bob), fill=core)
    d.ellipse((20, 25 + bob, 28, 32 + bob), fill=P["ink"])
    d.ellipse((21, 26 + bob, 27, 31 + bob), fill=core)


def draw_skitter(d, f, phase, sub) -> None:
    bob = -1 if phase == "tell" else (1 if phase == "idle" and sub == 1 else (-3 if phase == "attack" else 0))
    s = _stride(phase, sub)
    hull = P["bone"] if phase == "hurt" else P["emerald"]
    crest = P["amber"] if phase == "tell" else (P["red"] if phase == "attack" else P["moss"])
    # Six articulated legs
    for i, lx in enumerate((12, 22, 32)):
        off = s if i % 2 == 0 else -s
        y_tip = 34 if phase == "attack" else 44
        d.line((lx, 30 + bob, lx - 5 + off, y_tip), fill=P["ink"], width=3)
        d.line((lx, 30 + bob, lx - 4 + off, y_tip - 1), fill=P["dark"], width=1)
        d.line((lx + 2, 30 + bob, lx + 7 - off, y_tip), fill=P["ink"], width=3)
        d.line((lx + 2, 30 + bob, lx + 6 - off, y_tip - 1), fill=P["dark"], width=1)
    # Segmented chitin body & dorsal crest
    d.polygon([(8, 28 + bob), (18, 16 + bob), (32, 16 + bob), (40, 26 + bob), (34, 33 + bob), (12, 33 + bob)], fill=P["ink"])
    d.polygon([(11, 27 + bob), (19, 18 + bob), (31, 18 + bob), (37, 25 + bob), (32, 31 + bob), (14, 31 + bob)], fill=hull)
    d.polygon([(16, 16 + bob), (22, 10 + bob), (28, 16 + bob)], fill=crest)
    d.ellipse((30, 20 + bob, 36, 26 + bob), fill=P["ink"])
    d.ellipse((31, 21 + bob, 35, 25 + bob), fill=P["glow"] if phase == "recover" else crest)


def draw_turret(d, f, phase, sub, array_variant: bool) -> None:
    hover = int(math.sin(f * 0.7) * 1.5)
    body = P["bone"] if phase == "hurt" else (P["slate"] if not array_variant else P["steel"])
    core = P["glow"] if phase == "recover" else (P["amber"] if phase == "tell" else (P["red"] if phase == "attack" else P["cyan"]))
    # Tri-pod pedestal
    d.rectangle((17, 26, 31, 44), fill=P["ink"])
    d.rectangle((19, 28, 29, 43), fill=body)
    d.polygon([(12, 44), (19, 34), (29, 34), (36, 44)], fill=P["ink"])
    d.polygon([(15, 43), (20, 36), (28, 36), (33, 43)], fill=P["bronze" if not array_variant else "gold"])
    # Crystal eye housing
    d.ellipse((12, 8 + hover, 36, 30 + hover), fill=P["ink"])
    d.ellipse((14, 10 + hover, 34, 28 + hover), fill=body)
    rad = 7 if phase in ("tell", "attack") else 5
    d.ellipse((24 - rad, 19 + hover - rad, 24 + rad, 19 + hover + rad), fill=P["ink"])
    d.ellipse((25 - rad, 20 + hover - rad, 23 + rad, 18 + hover + rad), fill=core)
    if array_variant:
        # Twin orbiting auxiliary prisms (top & sides)
        for ox, oy, col in ((9, 14 - hover, P["cyan"]), (35, 14 - hover, P["amber"]), (22, 2 + hover, P["glow"])):
            d.polygon([(ox + 2, oy), (ox + 5, oy + 4), (ox + 2, oy + 8), (ox - 1, oy + 4)], fill=P["ink"])
            d.polygon([(ox + 2, oy + 1), (ox + 4, oy + 4), (ox + 2, oy + 7), (ox, oy + 4)], fill=col)


def draw_sentinel(d, f, phase, sub) -> None:
    hover = int(math.sin(f * 0.8) * 2.0)
    tilt = 3 if phase == "attack" else (-2 if phase == "tell" else 0)
    hull = P["bone"] if phase == "hurt" else P["steel"]
    trim = P["amber"] if phase == "tell" else P["bronze"]
    core = P["glow"] if phase == "recover" else (P["red"] if phase == "attack" else P["amber"])
    # Razor wing blades
    for sx in (-1, 1):
        wx = 6 if sx < 0 else 36
        d.polygon([(wx, 18 + hover), (wx + 6, 10 + hover), (wx + 6, 34 + hover)], fill=P["ink"])
        d.polygon([(wx + 2, 18 + hover), (wx + 5, 13 + hover), (wx + 5, 30 + hover)], fill=trim)
    # Angular Veraya carapace
    d.polygon([(14 + tilt, 10 + hover), (34 + tilt, 10 + hover), (38 + tilt, 26 + hover), (24 + tilt, 38 + hover), (10 + tilt, 26 + hover)], fill=P["ink"])
    d.polygon([(16 + tilt, 12 + hover), (32 + tilt, 12 + hover), (35 + tilt, 25 + hover), (24 + tilt, 35 + hover), (13 + tilt, 25 + hover)], fill=hull)
    d.rectangle((16 + tilt, 18 + hover, 32 + tilt, 24 + hover), fill=P["ink"])
    d.rectangle((18 + tilt, 20 + hover, 30 + tilt, 22 + hover), fill=core)


def draw_keeper(d, f, phase, sub) -> None:
    bob = 1 if phase == "idle" and sub == 1 else 0
    s = _stride(phase, sub)
    cloak = P["bone"] if phase == "hurt" else P["violet"]
    plate = P["silver"]
    core = P["glow"] if phase == "recover" else (P["gold"] if phase == "tell" else P["cyan"])
    # Tall hooded vestments
    d.polygon([(15, 38 + bob), (18, 12 + bob), (24, 6 + bob), (30, 12 + bob), (33 + s // 2, 43)], fill=P["ink"])
    d.polygon([(17, 37 + bob), (19, 13 + bob), (24, 8 + bob), (29, 13 + bob), (31 + s // 2, 41)], fill=cloak)
    d.rectangle((19, 15 + bob, 29, 25 + bob), fill=P["ink"])
    d.rectangle((20, 16 + bob, 28, 24 + bob), fill=plate)
    d.ellipse((21, 10 + bob, 27, 15 + bob), fill=P["ink"])
    d.rectangle((22, 12 + bob, 26, 13 + bob), fill=core)
    # Halberd pole & crescent blade
    hy = -6 if phase == "tell" else (4 if phase == "attack" else 0)
    hx = 35 if phase != "attack" else 39
    d.line((hx, 6 + bob + hy, hx, 44), fill=P["ink"], width=3)
    d.line((hx, 7 + bob + hy, hx, 43), fill=P["gold"], width=1)
    d.polygon([(hx, 6 + bob + hy), (hx + 7, 11 + bob + hy), (hx, 18 + bob + hy)], fill=core)


def draw_leech(d, f, phase, sub) -> None:
    pulse = int(math.sin(f * 1.1) * 2.0)
    body = P["bone"] if phase == "hurt" else P["emerald"]
    glow = P["glow"] if phase in ("tell", "recover") else P["cyan"]
    # Undulating tendrils
    for i, tx in enumerate((15, 21, 27, 33)):
        wob = int(math.sin(f * 0.9 + i) * 3.0)
        d.line((tx, 26, tx + wob, 40 + (2 if phase == "tell" else 0)), fill=P["ink"], width=3)
        d.line((tx, 26, tx + wob, 39), fill=body, width=1)
    # Bioluminescent sac
    r = 11 + pulse // 2
    d.ellipse((24 - r - 2, 20 - r - 2, 24 + r + 2, 20 + r + 2), fill=P["ink"])
    d.ellipse((24 - r, 20 - r, 24 + r, 20 + r), fill=body)
    d.ellipse((19, 15, 29, 25), fill=glow)


def draw_stalker(d, f, phase, sub, voruun_variant: bool) -> None:
    bob = -2 if phase == "tell" else (1 if phase == "idle" and sub == 1 else 0)
    s = _stride(phase, sub)
    hull = P["bone"] if phase == "hurt" else (P["magenta"] if voruun_variant else P["violet"])
    core = P["glow"] if phase == "recover" else (P["red"] if voruun_variant and phase in ("tell", "attack") else P["cyan"])
    # Elongated limbs
    d.line((18, 28 + bob, 14 + s, 44), fill=P["ink"], width=3)
    d.line((30, 28 + bob, 34 - s, 44), fill=P["ink"], width=3)
    # Horned cowl & narrow waist
    d.polygon([(14, 14 + bob), (19, 5 + bob), (24, 11 + bob), (29, 5 + bob), (34, 14 + bob), (30, 31 + bob), (18, 31 + bob)], fill=P["ink"])
    d.polygon([(16, 15 + bob), (20, 8 + bob), (24, 13 + bob), (28, 8 + bob), (32, 15 + bob), (28, 29 + bob), (20, 29 + bob)], fill=hull)
    if voruun_variant:
        # Twin golden apex crown fins
        d.polygon([(10, 18 + bob), (16, 9 + bob), (18, 20 + bob)], fill=P["gold"])
        d.polygon([(38, 18 + bob), (32, 9 + bob), (30, 20 + bob)], fill=P["gold"])
    # Claws extended during tell/attack
    cy_off = -4 if phase == "tell" else (5 if phase == "attack" else 0)
    d.line((14, 21 + bob, 8, 30 + bob + cy_off), fill=core, width=2)
    d.line((34, 21 + bob, 40, 30 + bob + cy_off), fill=core, width=2)
    d.ellipse((21, 16 + bob, 27, 22 + bob), fill=core)


def draw_forager_sheet(d, f, phase, sub, saturated: bool) -> None:
    bob = -1 if phase == "tell" else (1 if phase == "idle" and sub == 1 else 0)
    s = _stride(phase, sub)
    hide = P["bone"] if phase == "hurt" else (P["violet"] if saturated else P["emerald"])
    spine = P["magenta"] if saturated else P["moss"]
    eye = P["glow"] if phase == "recover" else (P["amber"] if phase == "tell" else P["red"])
    # Quadruped paws
    for lx in (11 + s, 19 - s, 28 + s, 35 - s):
        d.line((lx, 32 + bob, lx, 42), fill=P["ink"], width=3)
        d.line((lx, 32 + bob, lx, 41), fill=hide, width=1)
    # Torso & leaf/crystal dorsal spines
    d.polygon([(10, 27 + bob), (18, 17 + bob), (31, 19 + bob), (37, 28 + bob), (30, 34 + bob), (12, 33 + bob)], fill=P["ink"])
    d.polygon([(12, 26 + bob), (19, 19 + bob), (30, 20 + bob), (35, 27 + bob), (29, 32 + bob), (14, 31 + bob)], fill=hide)
    for sx in (15, 20, 25):
        d.polygon([(sx, 19 + bob), (sx - 2, 11 + bob), (sx + 4, 18 + bob)], fill=spine)
    # Bone skull mask & fang lunge
    mx = 4 if phase == "attack" else (-2 if phase == "tell" else 0)
    d.polygon([(27 + mx, 17 + bob), (38 + mx, 18 + bob), (41 + mx, 26 + bob), (32 + mx, 28 + bob)], fill=P["ink"])
    d.polygon([(29 + mx, 18 + bob), (37 + mx, 19 + bob), (39 + mx, 25 + bob), (33 + mx, 26 + bob)], fill=P["bone"])
    d.ellipse((32 + mx, 20 + bob, 36 + mx, 24 + bob), fill=eye)


def main() -> None:
    _make_sheet(lambda d, f, ph, s: draw_forager_sheet(d, f, ph, s, False), "enemy_e01_forager.png")
    _make_sheet(lambda d, f, ph, s: draw_forager_sheet(d, f, ph, s, True), "enemy_v02_forager.png")
    _make_sheet(lambda d, f, ph, s: draw_guard(d, f, ph, s, False), "enemy_e02_guard.png")
    _make_sheet(lambda d, f, ph, s: draw_guard(d, f, ph, s, True), "enemy_v01_metalguard.png")
    _make_sheet(draw_skitter, "enemy_e03_skitter.png")
    _make_sheet(lambda d, f, ph, s: draw_turret(d, f, ph, s, False), "enemy_e04_turret.png")
    _make_sheet(lambda d, f, ph, s: draw_turret(d, f, ph, s, True), "enemy_v03_prismarray.png")
    _make_sheet(draw_sentinel, "enemy_e05_sentinel.png")
    _make_sheet(draw_keeper, "enemy_e06_keeper.png")
    _make_sheet(draw_leech, "enemy_e07_leech.png")
    _make_sheet(lambda d, f, ph, s: draw_stalker(d, f, ph, s, False), "enemy_e08_stalker.png")
    _make_sheet(lambda d, f, ph, s: draw_stalker(d, f, ph, s, True), "enemy_v04_voruun.png")
    print("Generated 12 pixel-art enemy & variant sprite sheets in", OUT)


if __name__ == "__main__":
    main()
