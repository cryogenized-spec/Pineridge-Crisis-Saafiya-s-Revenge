"""Crop the supplied 4x3 illustration sheet into registered foliage tiles."""
from pathlib import Path
import sys

from PIL import Image

CELL = 96
CENTERS = [0, 418, 836, 1254, 1672]
ROWS = [0, 326, 622, 941]


def pack(source: Path, destination: Path) -> None:
    sheet = Image.open(source).convert("RGBA")
    if sheet.size != (1672, 941):
        raise ValueError("Expected the approved 1672 × 941 source sheet")
    atlas = Image.new("RGBA", (4 * CELL, 3 * CELL))
    for row in range(3):
        for column in range(4):
            plant = sheet.crop((CENTERS[column], ROWS[row], CENTERS[column + 1], ROWS[row + 1]))
            alpha = plant.getchannel("A")
            # Remove nearly transparent generated debris before computing the crop.
            alpha = alpha.point(lambda value: min(255, max(0, round((value - 30) * 255 / 215))))
            plant.putalpha(alpha)
            crop = alpha.getbbox()
            if crop is None:
                raise ValueError(f"Missing foliage at row {row}, column {column}")
            plant = plant.crop(crop)
            plant.thumbnail((86, 82), Image.Resampling.LANCZOS)
            x = column * CELL + (CELL - plant.width) // 2
            y = row * CELL + 87 - plant.height
            atlas.paste(plant, (x, y))
    atlas.save(destination, optimize=True)


if __name__ == "__main__":
    pack(Path(sys.argv[1]), Path(sys.argv[2]))
