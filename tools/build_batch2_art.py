"""Generate animated pixel-art sprite sheets for Batch 2 (Hydraulic World).
Uses the locked palette from tools/build_slice_art.py so pixel density
and color harmony match Aster and existing actors.
Rebuild: python tools/build_batch2_art.py
"""
from pathlib import Path
from PIL import Image, ImageDraw
import math

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "art/runtime"
OUT.mkdir(parents=True, exist_ok=True)

P = dict(
    ink="#111b2a",
    dark="#243447",
    cloth="#3c5865",
    blue="#638291",
    silver="#a6b8ad",
    light="#e2dcc2",
    bronze="#91704f",
    gold="#c5a572",
    green="#486955",
    moss="#829c6a",
    cyan="#56cdc4",
    glow="#aff5dc",
    soil="#394337",
    water="#284d59",
    amber="#e89a48",
    red="#d95b5b",
)


def make_warden_sheet() -> None:
    """96x96 x 12 frames: 0-1 idle, 2-3 tell, 4-5 slam, 6-7 recover, 8-9 hurt, 10-11 defeat."""
    W, H = 96, 96
    sheet = Image.new("RGBA", (W * 12, H))
    for f in range(12):
        im = Image.new("RGBA", (W, H))
        d = ImageDraw.Draw(im)
        bob = 1 if f in (1,) else 0
        tell = f in (2, 3)
        slam = f in (4, 5)
        rec = f in (6, 7)
        hurt = f in (8, 9)
        dead = f in (10, 11)
        sink = 18 if dead else (6 if slam else 0)
        arm_y = 20 if tell else (56 if slam else (42 + bob))
        core_c = P["glow"] if rec else (P["red"] if hurt else (P["amber"] if tell else P["cyan"]))
        shell = P["silver"] if hurt else P["blue"]
        trim = P["gold"] if not dead else P["dark"]

        # Twin hydraulic ram arms
        for ax in (10, 72):
            d.rectangle((ax, arm_y + sink, ax + 14, arm_y + 34 + sink), fill=P["ink"], outline=P["ink"])
            d.rectangle((ax + 2, arm_y + 2 + sink, ax + 12, arm_y + 32 + sink), fill=P["bronze"])
            d.rectangle((ax + 3, arm_y + 26 + sink, ax + 11, arm_y + 32 + sink), fill=trim)

        # Torso chassis
        d.rectangle((24, 18 + bob + sink, 72, 86), fill=P["ink"])
        d.rectangle((27, 21 + bob + sink, 69, 83), fill=shell)
        d.rectangle((30, 24 + bob + sink, 36, 78), fill=P["silver"])
        d.rectangle((60, 24 + bob + sink, 66, 78), fill=P["dark"])
        # Bronze shoulder arch + pressure gauge pipes
        d.rectangle((22, 22 + bob + sink, 74, 30 + bob + sink), fill=P["bronze"])
        d.rectangle((26, 24 + bob + sink, 70, 27 + bob + sink), fill=trim)
        # Head dome + visor
        d.rectangle((34, 10 + bob + sink, 62, 24 + bob + sink), fill=P["ink"])
        d.rectangle((37, 13 + bob + sink, 59, 22 + bob + sink), fill=P["dark"])
        d.rectangle((40, 16 + bob + sink, 56, 19 + bob + sink), fill=P["cyan"] if not dead else P["soil"])

        # Exposed central pressure core window
        core_open = rec or hurt or tell
        d.rectangle((38, 38 + bob + sink, 58, 62 + bob + sink), fill=P["ink"])
        if core_open:
            d.rectangle((41, 41 + bob + sink, 55, 59 + bob + sink), fill=core_c)
            d.rectangle((44, 44 + bob + sink, 52, 56 + bob + sink), fill=P["light"])
        else:
            d.rectangle((40, 40 + bob + sink, 56, 60 + bob + sink), fill=P["bronze"])
            d.line((40, 50 + bob + sink, 56, 50 + bob + sink), fill=P["ink"], width=2)

        # Slam impact wave hint on feet during frames 4-5
        if slam:
            d.rectangle((14, 82, 82, 88), fill=P["glow"])
        if dead and f == 11:
            d.line((30, 42, 62, 74), fill=P["ink"], width=3)
        sheet.paste(im, (W * f, 0))
    sheet.save(OUT / "boss_b01_warden.png")


def make_titan_sheet() -> None:
    """96x96 x 12 frames for Mossbound Titan: 0-1 idle, 2-3 tell, 4-5 sweep, 6-7 recover, 8-9 hurt, 10-11 defeat."""
    W, H = 96, 96
    sheet = Image.new("RGBA", (W * 12, H))
    for f in range(12):
        im = Image.new("RGBA", (W, H))
        d = ImageDraw.Draw(im)
        bob = 2 if f == 1 else 0
        tell = f in (2, 3)
        atk = f in (4, 5)
        rec = f in (6, 7)
        hurt = f in (8, 9)
        dead = f in (10, 11)
        sink = 20 if dead else 0
        bark = P["silver"] if hurt else P["bronze"]
        foliage = P["moss"] if not dead else P["soil"]
        core_col = P["glow"] if rec else (P["amber"] if tell else P["green"])

        # Root tendrils sweeping outward on attack
        reach = 14 if atk else (8 if tell else 2)
        for sx, dx in ((24, -1), (72, 1)):
            tip_x = sx + dx * reach
            tip_y = 66 + sink if atk else (46 + sink if tell else 76 + sink)
            d.line((sx, 54 + sink, tip_x, tip_y), fill=P["ink"], width=8)
            d.line((sx, 54 + sink, tip_x, tip_y), fill=bark, width=4)

        # Massive root body + mossy canopy crown
        d.polygon([(20, 86), (16, 48 + bob + sink), (30, 22 + bob + sink),
                   (66, 22 + bob + sink), (80, 48 + bob + sink), (76, 86)], fill=P["ink"])
        d.polygon([(24, 83), (20, 49 + bob + sink), (33, 25 + bob + sink),
                   (63, 25 + bob + sink), (76, 49 + bob + sink), (72, 83)], fill=bark)
        d.ellipse((18, 12 + bob + sink, 78, 42 + bob + sink), fill=P["green"], outline=P["ink"])
        d.ellipse((24, 16 + bob + sink, 70, 34 + bob + sink), fill=foliage)

        # Side core cavities (exposed during recovery)
        d.ellipse((37, 42 + bob + sink, 59, 64 + bob + sink), fill=P["ink"])
        d.ellipse((40, 45 + bob + sink, 56, 61 + bob + sink), fill=core_col)
        if tell or atk:
            for ox in (26, 64):
                d.ellipse((ox, 28 + sink, ox + 6, 34 + sink), fill=P["amber"])
        sheet.paste(im, (W * f, 0))
    sheet.save(OUT / "boss_b02_titan.png")


def make_waterwheel_and_machinery() -> None:
    # 128x128 rotating bronze waterwheel sprite
    W = 128
    ww = Image.new("RGBA", (W, W))
    d = ImageDraw.Draw(ww)
    c = W // 2
    d.ellipse((4, 4, W - 4, W - 4), outline=P["ink"], width=6)
    d.ellipse((8, 8, W - 8, W - 8), outline=P["bronze"], width=5)
    d.ellipse((24, 24, W - 24, W - 24), outline=P["gold"], width=3)
    for k in range(8):
        a = k * math.tau / 8.0
        x2, y2 = int(c + math.cos(a) * 58), int(c + math.sin(a) * 58)
        d.line((c, c, x2, y2), fill=P["ink"], width=5)
        d.line((c, c, x2, y2), fill=P["bronze"], width=3)
        px, py = int(c + math.cos(a) * 56), int(c + math.sin(a) * 56)
        d.rectangle((px - 5, py - 5, px + 5, py + 5), fill=P["gold"], outline=P["ink"])
    d.ellipse((c - 12, c - 12, c + 12, c + 12), fill=P["blue"], outline=P["ink"])
    d.ellipse((c - 5, c - 5, c + 5, c + 5), fill=P["cyan"])
    ww.save(OUT / "waterwheel_bronze.png")

    # 48x48 bronze cog wheel for Reliquary Works
    G = 48
    gear = Image.new("RGBA", (G, G))
    gd = ImageDraw.Draw(gear)
    gc = G // 2
    for k in range(8):
        a = k * math.tau / 8.0
        tx, ty = int(gc + math.cos(a) * 19), int(gc + math.sin(a) * 19)
        gd.rectangle((tx - 3, ty - 3, tx + 3, ty + 3), fill=P["gold"], outline=P["ink"])
    gd.ellipse((7, 7, G - 7, G - 7), fill=P["bronze"], outline=P["ink"])
    gd.ellipse((13, 13, G - 13, G - 13), fill=P["dark"], outline=P["ink"])
    gd.ellipse((19, 19, G - 19, G - 19), fill=P["cyan"])
    gear.save(OUT / "industrial_gear.png")

    # 48x16 animated 2-frame glassfin fish strip (24x16 per frame)
    fish = Image.new("RGBA", (48, 16))
    for f in range(2):
        fd = ImageDraw.Draw(fish)
        ox = f * 24
        wiggle = 1 if f == 1 else -1
        fd.polygon([(ox + 4, 8 + wiggle), (ox + 10, 5), (ox + 18, 8), (ox + 10, 11)], fill=P["cyan"], outline=P["ink"])
        fd.polygon([(ox + 16, 8), (ox + 22, 4 + wiggle), (ox + 22, 12 + wiggle)], fill=P["glow"], outline=P["ink"])
    fish.save(OUT / "glassfin_fish.png")


if __name__ == "__main__":
    make_warden_sheet()
    make_titan_sheet()
    make_waterwheel_and_machinery()
    print("BATCH2_ART_BUILT")
