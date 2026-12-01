"""Composite the art on existing tiles at 3x for the sheet and 4x for review."""

from functools import lru_cache
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

from draw import GROUNDS, HD, PALETTE, TILE


WORK = Path(__file__).resolve().parent


@lru_cache
def strip(name, directory="tiles"):
    return Image.open(HD / directory / f"{name}.png").convert("RGBA")


def tile(name, index):
    return strip(name).crop((index * TILE, 0, (index + 1) * TILE, TILE))


def terrain(name, columns, rows, start=0):
    canvas = Image.new("RGBA", (columns * TILE, rows * TILE))
    for y in range(rows):
        for x in range(columns):
            index = (x * 3 + y + x * y + start) % 4
            canvas.paste(tile(name, index), (x * TILE, y * TILE))
    return canvas


def decal_swatches(name, ground):
    for index in range(4):
        canvas = terrain(ground, 3, 3, index)
        canvas.alpha_composite(tile(f"decal_{name}", index), (TILE, TILE))
        yield canvas.crop((20, 20, 52, 52))


def glint_swatches(ground):
    for index in range(6):
        canvas = tile(ground, 2)
        frame = strip("water_glint", "sprites").crop((index * 12, 0, (index + 1) * 12, 6))
        canvas.alpha_composite(frame, (6, 9))
        yield canvas


def bridge_span(vertical):
    if vertical:
        canvas = terrain("water", 4, 6)
        edges = ("w", "e")
    else:
        canvas = terrain("water", 6, 4)
        edges = ("n", "s")
    for index in range(4):
        for side, edge in enumerate(edges):
            x, y = (1 + side, 1 + index) if vertical else (1 + index, 1 + side)
            position = (x * TILE, y * TILE)
            deck = tile("bridge", (x + y) % 4)
            if not vertical:
                deck = deck.transpose(Image.Transpose.ROTATE_90)
            canvas.paste(deck, position)
            canvas.alpha_composite(tile(f"bridge_rail_{edge}", index), position)
    if vertical:
        return canvas.crop((0, TILE, 4 * TILE, 5 * TILE))
    return canvas.crop((TILE, 0, 5 * TILE, 4 * TILE))


def near(image, scale):
    return image.resize((image.width * scale, image.height * scale), Image.Resampling.NEAREST)


def sheet(path, scale, names, *, water=False, bridges=False):
    margin = 20
    column = max(4 * (32 * scale + 10), 6 * (24 * scale + 10))
    text = ImageFont.load_default(size=14)
    small = ImageFont.load_default(size=12)
    title = ImageFont.load_default(size=24)
    graphics = []
    x = margin
    y = 74
    for name in names:
        for ground in GROUNDS[name]:
            swatches = list(decal_swatches(name, ground))
            graphics.append((x, y, f"decal_{name} / {ground}", swatches, ("1", "2", "3", "4")))
            if x == margin:
                x += column
            else:
                x = margin
                y += 32 * scale + 52
    if x != margin:
        y += 32 * scale + 52
    if water:
        for index, ground in enumerate(("water", "deep_water")):
            graphics.append((margin + index * column, y, f"water_glint / {ground}",
                             list(glint_swatches(ground)), tuple(str(n) for n in range(6))))
        y += 24 * scale + 52
    if bridges:
        graphics.extend([
            (margin, y, "bridge_rail_w / bridge_rail_e", [bridge_span(True)], ()),
            (2 * margin + 96 * scale, y, "bridge_rail_n / bridge_rail_s", [bridge_span(False)], ()),
        ])
        y += 96 * scale + 34

    canvas = Image.new("RGBA", (2 * margin + 2 * column, y + margin), PALETTE[0])
    draw = ImageDraw.Draw(canvas)
    draw.text((margin, 16), "Merchant's Mile / HD run 6", font=title, fill=PALETTE[7])
    draw.text((margin, 48), f"Terrain details, bridge rails and water glints / {scale}x",
              font=small, fill=PALETTE[30])
    for x, y, label, images, counts in graphics:
        draw.text((x, y), label, font=text, fill=PALETTE[7])
        for index, image in enumerate(images):
            canvas.paste(near(image, scale), (x, y + 23))
            if counts:
                draw.text((x, y + image.height * scale + 25), counts[index],
                          font=small, fill=PALETTE[30])
            x += image.width * scale + 10
    canvas.save(path)


def main():
    names = list(GROUNDS)
    sheet(HD / "contact_sheet_run6.png", 3, names, water=True, bridges=True)
    sheet(WORK / "review_dry_4x.png", 4, names[:6] + names[-1:])
    sheet(WORK / "review_wet_4x.png", 4, names[6:-1], water=True)
    sheet(WORK / "review_bridges_4x.png", 4, [], bridges=True)


if __name__ == "__main__":
    main()
