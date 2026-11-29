"""Generate animated 96x96 boss sprite sheets (B03-B06) and Batch 3-4 architectural props.
Rebuild: python tools/build_batch34_art.py
"""
from pathlib import Path
from PIL import Image, ImageDraw
import math

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "art/runtime"
OUT.mkdir(parents=True, exist_ok=True)

P = dict(
    ink="#111b2a",
    dark="#223042",
    steel="#5a6b78",
    silver="#b8c4c2",
    ivory="#e2dcc2",
    bronze="#8f6c47",
    gold="#cfa858",
    cyan="#56cdc4",
    glow="#aff5dc",
    violet="#7a549e",
    magenta="#b46dd4",
    obsidian="#291d38",
    amber="#e89a48",
    red="#d95b5b",
    green="#4f7c6b",
)


def make_colossus_sheet() -> None:
    """B03 Wayfinder Colossus: 96x96 x 12 frames."""
    W, H = 96, 96
    sheet = Image.new("RGBA", (W * 12, H))
    for f in range(12):
        im = Image.new("RGBA", (W, H))
        d = ImageDraw.Draw(im)
        bob = 1 if f == 1 else 0
        tell, atk, rec, hurt, dead = f in (2, 3), f in (4, 5), f in (6, 7), f in (8, 9), f in (10, 11)
        sink = 14 if dead else 0
        arm_off = -10 if tell else (8 if atk else 0)
        core = P["glow"] if rec else (P["red"] if hurt else (P["amber"] if tell else P["gold"]))
        body = P["ivory"] if hurt else P["steel"]

        # Floating pauldrons & stabilizer fins
        for sx in (-1, 1):
            px = 14 if sx < 0 else 66
            d.rectangle((px, 24 + bob + arm_off + sink, px + 16, 56 + bob + arm_off + sink), fill=P["ink"])
            d.rectangle((px + 2, 26 + bob + arm_off + sink, px + 14, 54 + bob + arm_off + sink), fill=P["bronze"])
            d.rectangle((px + 4, 28 + bob + arm_off + sink, px + 12, 34 + bob + arm_off + sink), fill=P["gold"])

        # Main monolith torso
        d.rectangle((26, 22 + bob + sink, 70, 88), fill=P["ink"])
        d.rectangle((29, 25 + bob + sink, 67, 85), fill=body)
        d.rectangle((32, 28 + bob + sink, 64, 34 + bob + sink), fill=P["gold"])
        d.rectangle((32, 68 + bob + sink, 64, 72 + bob + sink), fill=P["gold"])
        # Astrolabe sensor halo atop head
        cx, cy = 48, 16 + bob + sink
        d.ellipse((cx - 14, cy - 14, cx + 14, cy + 14), outline=P["ink"], width=3)
        d.ellipse((cx - 12, cy - 12, cx + 12, cy + 12), fill=P["dark"], outline=P["gold"], width=2)
        if tell or atk:
            ang = f * 0.8
            rx, ry = int(cx + math.cos(ang) * 11), int(cy + math.sin(ang) * 11)
            d.line((cx, cy, rx, ry), fill=P["glow"], width=2)
        d.ellipse((cx - 5, cy - 5, cx + 5, cy + 5), fill=core)
        # Central alignment aperture
        d.rectangle((39, 42 + bob + sink, 57, 62 + bob + sink), fill=P["ink"])
        d.rectangle((42, 45 + bob + sink, 54, 59 + bob + sink), fill=core if (rec or tell or hurt) else P["dark"])
        if rec:
            d.rectangle((45, 48 + bob + sink, 51, 56 + bob + sink), fill=P["ivory"])
        sheet.paste(im, (W * f, 0))
    sheet.save(OUT / "boss_b03_colossus.png")


def make_keeper_sheet() -> None:
    """B04 Reliquary Keeper: mithril sanctuary guardian with crystalline shield wings."""
    W, H = 96, 96
    sheet = Image.new("RGBA", (W * 12, H))
    for f in range(12):
        im = Image.new("RGBA", (W, H))
        d = ImageDraw.Draw(im)
        bob = -2 if f == 1 else 0
        tell, atk, rec, hurt, dead = f in (2, 3), f in (4, 5), f in (6, 7), f in (8, 9), f in (10, 11)
        sink = 16 if dead else 0
        wing_spread = 6 if tell else (10 if atk else 0)
        core = P["glow"] if rec else (P["red"] if hurt else (P["amber"] if tell else P["cyan"]))

        # Paired conductor crystals flanking body (dimmed on recover)
        wing_c = P["dark"] if (rec or dead) else P["cyan"]
        for side in (-1, 1):
            wx = 48 + side * (28 + wing_spread)
            pts = [(wx, 20 + bob + sink), (wx + side * 10, 44 + bob + sink), (wx, 68 + bob + sink), (wx - side * 6, 44 + bob + sink)]
            d.polygon(pts, fill=P["ink"])
            d.polygon([(x + (1 if x < wx else -1), y) for x, y in pts], fill=wing_c)

        # Symmetrical mithril chassis
        d.rectangle((30, 16 + bob + sink, 66, 84), fill=P["ink"])
        d.rectangle((33, 19 + bob + sink, 63, 81), fill=P["silver"] if not hurt else P["ivory"])
        d.rectangle((36, 22 + bob + sink, 60, 78), fill=P["dark"])
        # Crown arch
        d.polygon([(34, 18 + bob + sink), (48, 6 + bob + sink), (62, 18 + bob + sink)], fill=P["gold"], outline=P["ink"])
        # Shield aperture / exposed core
        d.ellipse((38, 36 + bob + sink, 58, 56 + bob + sink), fill=P["ink"])
        d.ellipse((41, 39 + bob + sink, 55, 53 + bob + sink), fill=core)
        if not rec and not dead:
            d.arc((24, 14 + bob + sink, 72, 82 + bob + sink), 200, 340, fill=P["cyan"], width=2)
        sheet.paste(im, (W * f, 0))
    sheet.save(OUT / "boss_b04_keeper.png")


def make_devourer_sheet() -> None:
    """B05 Rift Devourer: displaced Voruun predator with chitin plates & hunger maw."""
    W, H = 96, 96
    sheet = Image.new("RGBA", (W * 12, H))
    for f in range(12):
        im = Image.new("RGBA", (W, H))
        d = ImageDraw.Draw(im)
        bob = 2 if f == 1 else 0
        tell, atk, rec, hurt, dead = f in (2, 3), f in (4, 5), f in (6, 7), f in (8, 9), f in (10, 11)
        sink = 14 if dead else 0
        jaw = 8 if (tell or atk) else (2 if rec else 0)
        plate = P["silver"] if hurt else P["obsidian"]
        glow = P["glow"] if rec else (P["red"] if hurt else P["magenta"])

        # Back rift spines
        for idx, sx in enumerate((22, 36, 52, 66)):
            sh = 14 + (idx % 2) * 8 + (4 if tell else 0)
            d.polygon([(sx, 36 + bob + sink), (sx + 6, 36 - sh + bob + sink), (sx + 12, 36 + bob + sink)], fill=P["ink"])
            d.polygon([(sx + 2, 36 + bob + sink), (sx + 6, 39 - sh + bob + sink), (sx + 10, 36 + bob + sink)], fill=P["violet"])

        # Hunchback predator carapace
        d.ellipse((14, 28 + bob + sink, 78, 76 + bob + sink), fill=P["ink"])
        d.ellipse((18, 32 + bob + sink, 74, 72 + bob + sink), fill=plate)
        d.ellipse((24, 36 + bob + sink, 66, 54 + bob + sink), fill=P["violet"])
        # Predator legs
        for lx in (20, 34, 56, 68):
            d.rectangle((lx, 68 + sink, lx + 8, 88), fill=P["ink"])
            d.rectangle((lx + 2, 68 + sink, lx + 6, 86), fill=P["dark"])
        # Split mandibles & core eye
        d.rectangle((62, 40 + bob + sink - jaw, 86, 52 + bob + sink - jaw), fill=P["ink"])
        d.rectangle((62, 54 + bob + sink + jaw, 86, 66 + bob + sink + jaw), fill=P["ink"])
        d.rectangle((64, 42 + bob + sink - jaw, 82, 50 + bob + sink - jaw), fill=P["ivory"])
        d.rectangle((64, 56 + bob + sink + jaw, 82, 64 + bob + sink + jaw), fill=P["ivory"])
        d.ellipse((46, 44 + bob + sink, 62, 60 + bob + sink), fill=glow)
        sheet.paste(im, (W * f, 0))
    sheet.save(OUT / "boss_b05_devourer.png")


def make_guardian_sheet() -> None:
    """B06 Fold Guardian / Last Custodian: monumental tri-arch containment machine."""
    W, H = 96, 96
    sheet = Image.new("RGBA", (W * 12, H))
    for f in range(12):
        im = Image.new("RGBA", (W, H))
        d = ImageDraw.Draw(im)
        bob = 1 if f == 1 else 0
        tell, atk, rec, hurt, dead = f in (2, 3), f in (4, 5), f in (6, 7), f in (8, 9), f in (10, 11)
        sink = 16 if dead else 0
        crest = -6 if tell else (6 if atk else 0)
        core = P["glow"] if rec else (P["red"] if hurt else (P["magenta"] if atk else P["cyan"]))

        # Tri-arch shoulder crest
        for sx in (10, 70):
            d.rectangle((sx, 18 + crest + sink, sx + 16, 64 + sink), fill=P["ink"])
            d.rectangle((sx + 2, 20 + crest + sink, sx + 14, 62 + sink), fill=P["ivory"] if not hurt else P["glow"])
            d.rectangle((sx + 4, 24 + crest + sink, sx + 12, 30 + crest + sink), fill=P["gold"])

        # Monumental body chassis
        d.rectangle((24, 12 + bob + sink, 72, 88), fill=P["ink"])
        d.rectangle((27, 15 + bob + sink, 69, 85), fill=P["dark"])
        d.rectangle((30, 18 + bob + sink, 66, 30 + bob + sink), fill=P["ivory"])
        d.rectangle((30, 72 + bob + sink, 66, 80 + bob + sink), fill=P["gold"])
        # Tri-core reactor vertical array
        for cy in (36, 50, 64):
            d.ellipse((40, cy - 6 + bob + sink, 56, cy + 6 + bob + sink), fill=P["ink"])
            d.ellipse((43, cy - 4 + bob + sink, 53, cy + 4 + bob + sink), fill=core)
        sheet.paste(im, (W * f, 0))
    sheet.save(OUT / "boss_b06_guardian.png")


def make_props() -> None:
    # 1. Astrolabe Frame (96x96)
    im = Image.new("RGBA", (96, 96))
    d = ImageDraw.Draw(im)
    d.ellipse((6, 6, 90, 90), outline=P["ink"], width=5)
    d.ellipse((8, 8, 88, 88), outline=P["gold"], width=3)
    d.ellipse((22, 22, 74, 74), outline=P["bronze"], width=2)
    d.line((48, 8, 48, 88), fill=P["gold"], width=2)
    d.line((8, 48, 88, 48), fill=P["gold"], width=2)
    d.ellipse((40, 40, 56, 56), fill=P["ink"], outline=P["cyan"], width=2)
    im.save(OUT / "astrolabe_frame.png")

    # 2. Veraya Lab Terminal (48x64)
    im = Image.new("RGBA", (48, 64))
    d = ImageDraw.Draw(im)
    d.rectangle((6, 8, 42, 62), fill=P["ink"])
    d.rectangle((9, 11, 39, 59), fill=P["steel"])
    d.rectangle((12, 15, 36, 33), fill=P["dark"])
    d.rectangle((14, 17, 34, 31), fill=P["cyan"])
    d.line((16, 22, 32, 22), fill=P["ivory"], width=2)
    d.rectangle((14, 38, 34, 54), fill=P["dark"])
    d.rectangle((17, 42, 22, 46), fill=P["gold"])
    d.rectangle((26, 42, 31, 46), fill=P["amber"])
    im.save(OUT / "veraya_terminal.png")

    # 3. Memorial Monolith (40x72)
    im = Image.new("RGBA", (40, 72))
    d = ImageDraw.Draw(im)
    d.polygon([(8, 6), (32, 6), (36, 70), (4, 70)], fill=P["ink"])
    d.polygon([(10, 9), (30, 9), (33, 68), (7, 68)], fill=P["ivory"])
    d.rectangle((13, 18, 27, 54), fill=P["silver"])
    for ly in (22, 28, 34, 40, 46):
        d.line((15, ly, 25, ly), fill=P["steel"], width=2)
    im.save(OUT / "memorial_monolith.png")

    # 4. Stabilizer Pylon (48x80)
    im = Image.new("RGBA", (48, 80))
    d = ImageDraw.Draw(im)
    d.rectangle((10, 10, 38, 78), fill=P["ink"])
    d.rectangle((13, 13, 35, 75), fill=P["dark"])
    d.rectangle((16, 16, 32, 24), fill=P["gold"])
    d.rectangle((18, 28, 30, 62), fill=P["cyan"])
    d.rectangle((21, 30, 27, 60), fill=P["glow"])
    d.rectangle((8, 68, 40, 78), fill=P["bronze"], outline=P["ink"])
    im.save(OUT / "stabilizer_pylon.png")


if __name__ == "__main__":
    make_colossus_sheet()
    make_keeper_sheet()
    make_devourer_sheet()
    make_guardian_sheet()
    make_props()
    print("BATCH34_ART_GENERATED")
