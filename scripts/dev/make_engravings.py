"""Turns black-on-white engravings into the game's ink art (assets/ui): white becomes nothing, black becomes white ink
with the darkness as its opacity, so the game can print it in any colour (UiKit.draw_icon). Trimmed and centred.

    py -3.14 scripts/dev/make_engravings.py SOURCE_FOLDER name=version [name=version ...]

SOURCE_FOLDER holds name_1.png, name_2.png, ... as make_asset.py writes them. icon_* and map_* come out square 128 px,
face_* 160 x 200, vign_* 768 px wide. How the pictures were made: assets/ui/RECIPES.md.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "assets" / "ui"


def ink(path):
    grey = np.asarray(Image.open(path).convert("L"), dtype=np.float32) / 255.0
    # The paper is not pure white; what is nearly paper is paper.
    return np.clip((0.93 - grey) / 0.80, 0.0, 1.0)


def trim(dark, margin):
    rows, cols = np.where(dark > 0.12)
    top, bottom, left, right = rows.min(), rows.max() + 1, cols.min(), cols.max() + 1
    return np.pad(dark[top:bottom, left:right], margin)


def fit(dark, width, height):
    image = Image.fromarray((dark * 255).astype(np.uint8))
    scale = min(width / image.width, height / image.height)
    image = image.resize((max(1, round(image.width * scale)), max(1, round(image.height * scale))), Image.LANCZOS)
    sheet = Image.new("L", (width, height), 0)
    sheet.paste(image, ((width - image.width) // 2, (height - image.height) // 2))
    return sheet


def main():
    source = Path(sys.argv[1])
    OUT.mkdir(parents=True, exist_ok=True)
    for pair in sys.argv[2:]:
        name, version = pair.split("=")
        saved = name
        if ":" in name:
            name, saved = name.split(":")
        dark = ink(source / f"{name}_{version}.png")
        if saved.startswith("face_"):
            sheet = fit(trim(dark, 4), 160, 200)
        elif saved.startswith("vign_"):
            trimmed = trim(dark, 0)
            sheet = fit(trimmed, 768, round(768 * trimmed.shape[0] / trimmed.shape[1]))
        else:
            sheet = fit(trim(dark, 6), 128, 128)
        # Small art loses its fine lines: a little more ink.
        alpha = sheet.point(lambda value: min(255, round(value * 1.25)))
        art = Image.merge("LA", (Image.new("L", sheet.size, 255), alpha)).convert("RGBA")
        art.save(OUT / f"{saved}.png", optimize=True)
        print(saved, art.size)


main()
