from PIL import Image, ImageDraw
import os, subprocess

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PXL_ANIMS = os.path.join(ROOT, "art", "previews", "_pxl_v3", "out", "anims")
OUT_CONCEPTS = os.path.join(ROOT, "art", "previews", "aster_redesign_concepts_v3.png")
OUT_BENCH = os.path.join(ROOT, "art", "previews", "aster_v3_benchmarks.png")

CONCEPTS = [
    (
        "hunter_bench",
        "1. EXPEDITION HUNTER",
        "Athletic (39px, 1:3.5) | Split Crimson Scarf",
        "Waist Echo Flask | Bronze Pauldron",
        "Two-Handed Compact Pulse Carbine",
    ),
    (
        "wanderer_bench",
        "2. ECHO WANDERER",
        "Tall Shrouded (43px, 1:3.9) | Cowl + Poncho",
        "Swinging Hip Echo Lantern | Gleaming Eyes",
        "Long Ancient-Hybrid Relic Carbine",
    ),
    (
        "artificer_bench",
        "3. AETHER ARTIFICER",
        "Broad Vanguard (38px, 1:3.4) | Armored Plates",
        "Dorsal Twin Reactor Pack | Brass Goggles",
        "Underslung Heavy Pulse Cannon + Conduit",
    ),
]

def load_strip(name: str):
    # Check both _pxl_v3/out/anims and _pxl_v3/anims depending on pxl out layout
    candidates = [
        os.path.join(ROOT, "art", "previews", "_pxl_v3", "anims", f"{name}.png"),
        os.path.join(ROOT, "art", "previews", "_pxl_v3", "out", "anims", f"{name}.png"),
    ]
    for path in candidates:
        if os.path.exists(path):
            return Image.open(path).convert("RGBA")
    raise FileNotFoundError(f"Missing strip for {name}: checked {candidates}")

def make_silhouette(frame_img: Image.Image) -> Image.Image:
    sil = Image.new("RGBA", frame_img.size, (0, 0, 0, 0))
    px = frame_img.load()
    out = sil.load()
    for y in range(frame_img.height):
        for x in range(frame_img.width):
            if px[x, y][3] > 20:
                out[x, y] = (232, 246, 245, 255)
    return sil

def build_concepts_plate():
    W, H = 960, 620
    canvas = Image.new("RGBA", (W, H), (16, 23, 34, 255))
    d = ImageDraw.Draw(canvas)
    d.rectangle([0, 0, W, 52], fill=(22, 33, 48, 255))
    d.line([0, 52, W, 52], fill=(82, 224, 206, 255), width=2)
    d.text((22, 12), "ASTER CHARACTER REDESIGN (V3) - THREE DISTINCT CONCEPTS FOR APPROVAL", fill=(234, 248, 246, 255))
    d.text((22, 30), "Built with pxl pixel-art DSL + verified in LibreSprite 1.1 | Unrelated silhouettes, proportions, Echo Collectors & weapons", fill=(154, 202, 210, 255))

    col_w = 300
    for idx, (anim_key, title, desc1, desc2, desc3) in enumerate(CONCEPTS):
        strip = load_strip(anim_key)
        idle_1x = strip.crop((0, 0, 48, 56))
        x0 = 20 + idx * 310
        y0 = 68
        d.rectangle([x0, y0, x0 + col_w, y0 + 532], fill=(22, 32, 46, 255), outline=(56, 98, 114, 255), width=2)
        d.rectangle([x0, y0, x0 + col_w, y0 + 30], fill=(30, 46, 64, 255))
        d.text((x0 + 12, y0 + 9), title, fill=(118, 248, 224, 255))

        # 5x Enlarged pixel inspection card (240x280)
        card_x, card_y = x0 + 30, y0 + 42
        d.rectangle([card_x - 2, card_y - 2, card_x + 242, card_y + 282], fill=(34, 48, 66, 255), outline=(72, 116, 134, 255))
        big_5x = idle_1x.resize((48 * 5, 56 * 5), Image.Resampling.NEAREST)
        canvas.alpha_composite(big_5x, (card_x, card_y))
        d.text((card_x + 6, card_y + 6), "5x Pixel Inspection (48x56)", fill=(168, 214, 220, 255))

        # Gameplay 1x strips (Dark Cave + Sunlit Moss Biome backgrounds) & Pure Silhouette at 2x
        row_y = y0 + 338
        # 1x Dark Cave
        d.rectangle([x0 + 14, row_y, x0 + 92, row_y + 82], fill=(20, 26, 36, 255), outline=(66, 88, 108, 255))
        d.rectangle([x0 + 14, row_y + 64, x0 + 92, row_y + 82], fill=(42, 54, 68, 255))
        canvas.alpha_composite(idle_1x, (x0 + 29, row_y + 14))
        d.text((x0 + 18, row_y + 4), "1x Dark", fill=(160, 190, 200, 255))

        # 1x Moss Wilds
        d.rectangle([x0 + 102, row_y, x0 + 180, row_y + 82], fill=(92, 132, 146, 255), outline=(66, 88, 108, 255))
        d.rectangle([x0 + 102, row_y + 64, x0 + 180, row_y + 82], fill=(64, 98, 56, 255))
        canvas.alpha_composite(idle_1x, (x0 + 117, row_y + 14))
        d.text((x0 + 106, row_y + 4), "1x Wilds", fill=(20, 32, 36, 255))

        # 1.5x Silhouette test
        d.rectangle([x0 + 190, row_y, x0 + 286, row_y + 82], fill=(10, 14, 20, 255), outline=(88, 128, 142, 255))
        sil_15x = make_silhouette(idle_1x).resize((72, 84), Image.Resampling.NEAREST)
        canvas.alpha_composite(sil_15x, (x0 + 202, row_y - 2))
        d.text((x0 + 195, row_y + 4), "Silhouette", fill=(120, 225, 210, 255))

        # Trait specs
        d.text((x0 + 14, y0 + 434), desc1, fill=(238, 244, 240, 255))
        d.text((x0 + 14, y0 + 456), desc2, fill=(138, 232, 218, 255))
        d.text((x0 + 14, y0 + 478), desc3, fill=(240, 210, 140, 255))
        d.text((x0 + 14, y0 + 502), "Pending user concept approval -> 24 clips", fill=(154, 178, 192, 255))

    canvas.save(OUT_CONCEPTS)
    print("WROTE", OUT_CONCEPTS)

def build_benchmark_plate():
    # Limited 4-clip animation benchmark per concept: Idle (0-1), Run (2-5), Jump/Land (6-7), Fire (8-9)
    cell_w, cell_h = 48 * 2, 56 * 2 # 96x112 at 2x scale
    W = 1040
    H = 68 + 3 * (cell_h + 36) + 20
    canvas = Image.new("RGBA", (W, H), (15, 22, 32, 255))
    d = ImageDraw.Draw(canvas)
    d.rectangle([0, 0, W, 52], fill=(22, 33, 48, 255))
    d.line([0, 52, W, 52], fill=(82, 224, 206, 255), width=2)
    d.text((20, 12), "ASTER V3 LIMITED 4-CLIP ANIMATION BENCHMARK (2x PIXEL SCALE)", fill=(234, 248, 246, 255))
    d.text((20, 30), "Clips per candidate: Idle (fr 1-2) | Run Cycle (fr 3-6) | Jump & Land (fr 7-8) | Fire & Recoil (fr 9-10)", fill=(154, 202, 210, 255))

    frame_labels = ["Idle 1", "Idle 2", "Run 1", "Run 2", "Run 3", "Run 4", "Jump Air", "Land", "Fire Recoil", "Follow-Thru"]
    for row, (anim_key, title, _1, _2, _3) in enumerate(CONCEPTS):
        strip = load_strip(anim_key)
        y_top = 66 + row * (cell_h + 36)
        d.rectangle([16, y_top, W - 16, y_top + cell_h + 28], fill=(22, 32, 46, 255), outline=(56, 98, 114, 255))
        d.text((26, y_top + 6), title, fill=(118, 248, 224, 255))
        for f in range(10):
            fx = 26 + f * (cell_w + 4)
            fy = y_top + 22
            d.rectangle([fx, fy, fx + cell_w, fy + cell_h], fill=(28, 40, 56, 255), outline=(44, 68, 86, 255))
            fr = strip.crop((f * 48, 0, (f + 1) * 48, 56)).resize((cell_w, cell_h), Image.Resampling.NEAREST)
            canvas.alpha_composite(fr, (fx, fy))
            d.text((fx + 4, fy + 3), frame_labels[f], fill=(176, 204, 212, 255))
    canvas.save(OUT_BENCH)
    print("WROTE", OUT_BENCH)

if __name__ == "__main__":
    build_concepts_plate()
    build_benchmark_plate()
