"""Generate crisp 64x64 pixel-art game icon for Echoes of the Aether: Aster."""
from pathlib import Path
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / "art/runtime/aster_icon.png"


def main() -> None:
    img = Image.new("RGBA", (64, 64), (17, 27, 41, 255))
    draw = ImageDraw.Draw(img)
    # Bordered obsidian & cyan-gold frame
    draw.rectangle([2, 2, 61, 61], outline=(86, 205, 196, 255), width=2)
    draw.rectangle([5, 5, 58, 58], outline=(38, 62, 84, 255), width=1)
    # Atmospheric mountain dusk band
    draw.polygon([(6, 48), (20, 32), (32, 42), (46, 28), (57, 46), (57, 57), (6, 57)], fill=(28, 44, 64, 255))
    # Glowing central Echo diamond
    draw.polygon([(32, 10), (49, 29), (32, 50), (15, 29)], fill=(38, 128, 126, 255))
    draw.polygon([(32, 13), (45, 29), (32, 46), (19, 29)], fill=(94, 242, 214, 255))
    draw.polygon([(32, 17), (40, 29), (32, 41), (24, 29)], fill=(198, 255, 244, 255))
    # Gold orbital ring & star glints
    draw.arc([12, 20, 52, 40], start=195, end=355, fill=(246, 213, 122, 230), width=2)
    for sx, sy in [(14, 14), (50, 14), (48, 48), (16, 46)]:
        draw.point((sx, sy), fill=(246, 213, 122, 255))
        draw.point((sx + 1, sy), fill=(174, 249, 235, 190))
    OUT.parent.mkdir(parents=True, exist_ok=True)
    img.save(OUT)
    print("WROTE", OUT)


if __name__ == "__main__":
    main()
