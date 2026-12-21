"""Generate LangkahKerja launcher and web icons from the Tangga Tumbuh mark.

Run from the project root with Python + Pillow:
    python tool/generate_brand_assets.py

The mark is three ascending Pine/Sage/Honey steps with a rising sun. No text,
gradients, or shadows so it stays legible at favicon and notification sizes.
"""

from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
PINE = (18, 60, 51, 255)
PINE_DARK = (11, 42, 36, 255)
CREAM = (247, 245, 240, 255)
HONEY = (242, 178, 92, 255)
TRANSPARENT = (0, 0, 0, 0)

# Master geometry in a 1024 square. Steps are drawn bottom-left to top-right.
STEPS = [(232, 548), (361, 417), (490, 286)]
STEP_SIZE = 170
STEP_RADIUS = 34
SUN_CENTER = (742, 282)
SUN_RADIUS = 50


def draw_mark(size, *, background=None, fg=CREAM, sun=HONEY, scale=1.0):
    """Draw the mark at `size` px with optional rounded background."""
    ss = 4
    dim = size * ss
    image = Image.new("RGBA", (dim, dim), TRANSPARENT)
    draw = ImageDraw.Draw(image)
    if background is not None:
        draw.rounded_rectangle(
            (0, 0, dim - 1, dim - 1), radius=int(dim * 0.225), fill=background
        )
    factor = dim / 1024 * scale
    offset = dim * (1 - scale) / 2
    for x, y in STEPS:
        left, top = x * factor + offset, y * factor + offset
        side = STEP_SIZE * factor
        draw.rounded_rectangle(
            (left, top, left + side, top + side),
            radius=STEP_RADIUS * factor,
            fill=fg,
        )
    cx, cy = SUN_CENTER[0] * factor + offset, SUN_CENTER[1] * factor + offset
    r = SUN_RADIUS * factor
    draw.ellipse((cx - r, cy - r, cx + r, cy + r), fill=sun)
    return image.resize((size, size), Image.Resampling.LANCZOS)


def save(image, relative):
    path = ROOT / relative
    path.parent.mkdir(parents=True, exist_ok=True)
    image.save(path, optimize=True)
    print("wrote", relative)


def main():
    # Legacy Android launcher icon: rounded Pine tile.
    for density, size in {
        "mdpi": 48,
        "hdpi": 72,
        "xhdpi": 96,
        "xxhdpi": 144,
        "xxxhdpi": 192,
    }.items():
        save(
            draw_mark(size, background=PINE),
            f"android/app/src/main/res/mipmap-{density}/ic_launcher.png",
        )

    # Android 12 splash mark (transparent, drawn on Warm Porcelain).
    save(
        draw_mark(512, scale=0.58),
        "android/app/src/main/res/drawable/splash_mark.png",
    )

    # Web and PWA icons.
    save(draw_mark(32, background=PINE), "web/favicon.png")
    save(draw_mark(192, background=PINE), "web/icons/Icon-192.png")
    save(draw_mark(512, background=PINE), "web/icons/Icon-512.png")
    save(draw_mark(192, background=PINE, scale=0.72), "web/icons/Icon-maskable-192.png")
    save(draw_mark(512, background=PINE, scale=0.72), "web/icons/Icon-maskable-512.png")
    save(draw_mark(512, background=PINE), "assets/branding/icon-512.png")

    # Master SVG for documentation and future exports.
    parts = [
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">',
        '  <rect width="1024" height="1024" rx="230" fill="#123C33"/>',
    ]
    for x, y in STEPS:
        parts.append(
            f'  <rect x="{x}" y="{y}" width="{STEP_SIZE}" height="{STEP_SIZE}" '
            f'rx="{STEP_RADIUS}" fill="#F7F5F0"/>'
        )
    parts += [
        f'  <circle cx="{SUN_CENTER[0]}" cy="{SUN_CENTER[1]}" r="{SUN_RADIUS}" fill="#F2B25C"/>',
        "</svg>",
    ]
    svg = ROOT / "assets/branding/langkahkerja-mark.svg"
    svg.parent.mkdir(parents=True, exist_ok=True)
    svg.write_text("\n".join(parts) + "\n", encoding="utf-8")
    print("wrote", svg.relative_to(ROOT))


if __name__ == "__main__":
    main()
