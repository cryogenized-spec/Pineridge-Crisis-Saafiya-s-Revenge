"""Render cursor components based on the reticle sheet shown in the design brief."""
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1] / "assets" / "ui" / "reticles"
SCALE = 4
INK = "#191514"
KEYLINE = "#423a34"
IVORY = "#f8efdc"
SHADOW = "#bbae99"
RED = "#e8383c"


def draw_arm(tactical):
    image = Image.new("RGBA", (13 * SCALE, 17 * SCALE))
    draw = ImageDraw.Draw(image)

    def capsule(bounds, color, radius):
        draw.rounded_rectangle(tuple(round(value * SCALE) for value in bounds),
                               radius=round(radius * SCALE), fill=color)

    if tactical:
        capsule((.5, 5.1, 12.5, 11.9), KEYLINE, 2.2)
        capsule((1, 5.6, 12, 11.4), INK, 1.8)
    capsule((2.7, .45, 10.3, 16.55), KEYLINE, 2.2)
    capsule((3.15, .85, 9.85, 16.15), INK, 1.8)
    if tactical:
        capsule((2.55, 7, 10.45, 10), SHADOW, .55)
        capsule((2.65, 7, 10.35, 9.48), IVORY, .55)
    capsule((4.9, 2.58, 8.1, 14.32), SHADOW, .55)
    capsule((5, 2.6, 7.55, 14.17), IVORY, .50)
    return image


def symbol(kind):
    image = Image.new("RGBA", (42 * SCALE, 42 * SCALE))
    draw = ImageDraw.Draw(image)

    def coords(values):
        return tuple(round(value * SCALE) for value in values)

    def arc(start, end, color, width):
        draw.arc(coords((3.5, 3.5, 38.5, 38.5)), start, end,
                 fill=color, width=round(width * SCALE))

    def line(points, color, width):
        draw.line([coords(point) for point in points], fill=color, width=round(width * SCALE))

    def poly(points, color, outline=None):
        draw.polygon([coords(point) for point in points], fill=color, outline=outline, width=SCALE)

    if kind == "unavailable":
        for vector in ((1, 0), (0, 1), (-1, 0), (0, -1)):
            x, y = vector
            points = [(21 + x * 4, 21 + y * 4), (21 + x * 13, 21 + y * 13)]
            line(points, INK, 5.2)
            line(points, IVORY, 2.8)
        line([(8.6, 32.4), (33.4, 9.1)], INK, 7)
        arc(0, 360, INK, 6.1)
        line([(8.6, 32.4), (33.4, 9.1)], RED, 4.1)
        arc(0, 360, RED, 4.0)
    else:
        for start, end, tint in ((178, 293, IVORY), (1, 132, RED), (294, 321, RED)):
            arc(start, end, INK, 5.6)
            arc(start, end, tint, 3.25)
        poly([(29.8, 4.6), (38.8, 4.7), (36.5, 13.8), (34.5, 9.8)], RED, INK)
        poly([(11.7, 37.6), (3.6, 37.7), (5.1, 28.8), (7.9, 33)], RED, INK)
        for x, top in ((13.2, 15.9), (20.9, 12.9), (28.6, 15.3)):
            poly([(x - 2.9, 28.6), (x - 2.6, top + 4), (x, top),
                  (x + 2.65, top + 4), (x + 2.9, 28.6)], "#b98751", INK)
            line([(x - .9, top + 4.4), (x - .9, 27.4)], "#f7d99c", 1.1)
            line([(x - 1.9, 26.8), (x + 2, 26.8)], "#6a492f", .8)
    return image


if __name__ == "__main__":
    ROOT.mkdir(exist_ok=True, parents=True)
    for name in ("cross", "tactical"):
        # Rotate the same artwork to keep all four independent arm sockets aligned.
        source = draw_arm(name == "tactical")
        for direction, angle in zip(("north", "east", "south", "west"), (0, -90, 180, 90)):
            frame = source.rotate(angle, expand=True)
            size = tuple(value // 2 for value in frame.size)
            frame.resize(size, Image.Resampling.LANCZOS).save(ROOT / f"{name}_{direction}.png")
    for name in ("reload", "unavailable"):
        symbol(name).resize((84, 84), Image.Resampling.LANCZOS).save(ROOT / f"{name}.png")
