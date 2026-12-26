"""Builds every app icon size from assets/doc_scanner.png (needs Pillow).

Run from the project root after replacing the source: python tool/generate_app_icons.py
The source itself is never changed.
"""
from pathlib import Path

from PIL import Image, ImageDraw

SOURCE = Path("assets/doc_scanner.png")
RES = Path("android/app/src/main/res")
DENSITIES = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}
EDGE = 4  # the source has a thin black line around it
CORNER = 0.24  # corner radius of the logo tile, as a share of its width
# Width of the artwork in the 108 dp adaptive icon. Everything important fits
# the 66 dp safe circle, and the image edge stays outside the 72 dp mask.
ADAPTIVE_ART_DP = 75


def tile(source: Image.Image, size: int) -> Image.Image:
    """The artwork with rounded, smooth corners."""
    mask = Image.new("L", (size * 4, size * 4), 0)
    end = size * 4 - 1
    ImageDraw.Draw(mask).rounded_rectangle(
        (0, 0, end, end), radius=size * 4 * CORNER, fill=255
    )
    art = source.resize((size, size), Image.LANCZOS).convert("RGBA")
    art.putalpha(mask.resize((size, size), Image.LANCZOS))
    return art


def on_canvas(art: Image.Image, size: int) -> Image.Image:
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    offset = (size - art.width) // 2
    canvas.paste(art, (offset, offset))
    return canvas


def save(image: Image.Image, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    image.save(path, optimize=True)


def main() -> None:
    full = Image.open(SOURCE).convert("RGB")
    source = full.crop((EDGE, EDGE, full.width - EDGE, full.height - EDGE))
    for name, scale in DENSITIES.items():
        art = round(ADAPTIVE_ART_DP * scale / 2) * 2
        save(
            on_canvas(
                source.resize((art, art), Image.LANCZOS).convert("RGBA"),
                round(108 * scale),
            ),
            RES / f"mipmap-{name}" / "ic_launcher_foreground.png",
        )
        save(
            on_canvas(tile(source, round(44 * scale)), round(48 * scale)),
            RES / f"mipmap-{name}" / "ic_launcher.png",
        )
        save(
            tile(source, round(96 * scale)),
            RES / f"drawable-{name}" / "launch_logo.png",
        )
    save(source.resize((384, 384), Image.LANCZOS), Path("assets/images/app_logo.png"))


if __name__ == "__main__":
    main()
