"""Build the 3x contact sheet and 4x review sheets from the delivered PNGs."""

from PIL import Image, ImageDraw, ImageFont

from draw import DECALS, HD, TILE, TILES, WORK

BG = "#21262a"
PANEL = "#303738"
INK = "#f3e6c5"
MUTED = "#b2bab0"


def frames(path):
    with Image.open(path) as strip:
        return [strip.crop((i * TILE, 0, (i + 1) * TILE, TILE)) for i in range(4)]


def zoom(image, scale):
    return image.resize((image.width * scale, image.height * scale), Image.Resampling.NEAREST)


def terrain_patch(grounds, decal, index):
    # An undecorated border surrounds each variant to show its ground context.
    patch = Image.new("RGBA", (3 * TILE, 3 * TILE))
    for y in range(3):
        for x in range(3):
            patch.paste(grounds[(index + 3 * x + y) % 4], (x * TILE, y * TILE))
    patch.alpha_composite(decal, (TILE, TILE))
    return patch.crop((TILE - 5, TILE - 5, 2 * TILE + 5, 2 * TILE + 5))


def rut_patch(grounds, decals, vertical):
    width, height = (3, 4) if vertical else (4, 3)
    patch = Image.new("RGBA", (width * TILE, height * TILE))
    for y in range(height):
        for x in range(width):
            patch.paste(grounds[(x + 3 * y) % 4], (x * TILE, y * TILE))
    for i, decal in enumerate(decals):
        x, y = (1, i) if vertical else (i, 1)
        patch.alpha_composite(decal, (x * TILE, y * TILE))
    if vertical:
        return patch.crop((TILE - 5, 0, 2 * TILE + 5, patch.height))
    return patch.crop((0, TILE - 5, patch.width, 2 * TILE + 5))


def draw_context(canvas, name, ground, decals, x, y, scale):
    tiles = frames(TILES / f"{ground}.png")
    next_x = x
    if name.startswith("ruts_"):
        vertical = name == "ruts_v"
        joined = rut_patch(tiles, decals, vertical)
        if vertical and scale == 3:
            # The compact contact sheet shows two pairs of vertical segments.
            half = joined.height // 2
            samples = [joined.crop((0, start, joined.width, start + half)) for start in (0, half)]
        else:
            samples = [joined]
        for sample in samples:
            canvas.paste(zoom(sample, scale), (next_x, y))
            next_x += sample.width * scale + 6
    else:
        next_x += 6
    for i, decal in enumerate(decals):
        patch = terrain_patch(tiles, decal, i)
        if name.startswith("ruts_"):
            # Tight crops give each segment its own ground view.
            patch = patch.crop((5, 5, 29, 29))
        canvas.paste(zoom(patch, scale), (next_x, y))
        next_x += patch.width * scale + 6


def context_height(name, scale):
    height = 34
    if name == "ruts_v":
        height = 48 if scale == 3 else 96
    return height * scale + 20


def card_height(name, grounds, scale):
    return 30 + len(grounds) * context_height(name, scale)


def draw_card(canvas, name, grounds, decals, x, y, width, scale, raw=False):
    d = ImageDraw.Draw(canvas)
    font = ImageFont.load_default(size=15)
    small = ImageFont.load_default(size=12)
    right = x + width - 1
    bottom = y + card_height(name, grounds, scale) - 1
    d.rectangle((x, y, right, bottom), fill=PANEL)
    d.text((x + 12, y + 6), f"decal_{name}", font=font, fill=INK)
    raw_x = right - 4 * (TILE * scale + 6) - 8
    for ground in grounds:
        d.text((x + 12, y + 27), ground, font=small, fill=MUTED)
        draw_context(canvas, name, ground, decals, x + 6, y + 45, scale)
        if raw:
            d.text((raw_x, y + 27), "transparent variants", font=small, fill=MUTED)
            for i, decal in enumerate(decals):
                swatch = Image.new("RGBA", (TILE, TILE), BG)
                swatch.alpha_composite(decal)
                canvas.paste(zoom(swatch, scale), (raw_x + i * (TILE * scale + 6), y + 45))
        y += context_height(name, scale)


def sheet(groups, path, scale, columns, width, title, raw=False):
    gap = 12
    rows = [groups[i:i + columns] for i in range(0, len(groups), columns)]
    heights = [max(card_height(name, grounds, scale) for name, (grounds, _) in row) for row in rows]
    canvas = Image.new("RGB", (2 * gap + columns * width + (columns - 1) * gap,
                               66 + sum(heights) + gap * len(rows)), BG)
    d = ImageDraw.Draw(canvas)
    d.text((gap, 9), title, font=ImageFont.load_default(size=23), fill=INK)
    caption = f"Native 24 px variants at {scale}x  /  Existing HD terrain"
    d.text((gap, 39), caption, font=ImageFont.load_default(size=14), fill=MUTED)
    y = 60
    for row, height in zip(rows, heights):
        for column, (name, (grounds, _)) in enumerate(row):
            decals = frames(TILES / f"decal_{name}.png")
            draw_card(canvas, name, grounds, decals, gap + column * (width + gap), y, width, scale, raw)
        y += height + gap
    canvas.save(path)


def main():
    groups = list(DECALS.items())
    sheet(groups, HD / "contact_sheet_run5.png", 3, 2, 616,
          "MERCHANT'S MILE / HD RUN 5 / GROUND DECALS")
    for first, last, title in ((0, 4, "Road details"), (4, 6, "Cart ruts"), (6, 10, "Paving"),
                               (10, 15, "Grass"), (15, 19, "Forest floor"), (19, 21, "Hills and mountain")):
        sheet(groups[first:last], WORK / f"review_{first:02}.png", 4, 1, 1260, title, raw=True)


if __name__ == "__main__":
    main()
