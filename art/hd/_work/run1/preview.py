import sys

from PIL import Image, ImageDraw, ImageFont

from tiles import ART, HD, WORK, GROUNDS, OBJECTS, read_strip, composite

NEAREST = Image.Resampling.NEAREST
BG = "#23272b"
PANEL = "#31393a"
TEXT = "#e9e7d7"
MUTED = "#bec8be"


def font(size, bold=False):
    try:
        return ImageFont.truetype("consolab.ttf" if bold else "consola.ttf", size)
    except OSError:
        return ImageFont.load_default(size)


def title(image, x, y, text, size=16, fill=TEXT, bold=False):
    ImageDraw.Draw(image).text((x, y), text, font=font(size, bold), fill=fill)


def path_for(name, legacy):
    if legacy and name == "ford":
        return WORK / "ford_legacy.png"
    return (ART if legacy else HD) / "tiles" / (name + ".png")


def paste_scale(board, image, xy, size):
    board.alpha_composite(image.resize(size, NEAREST), xy)


def tiled(cells, arrangement):
    size = cells[0].width
    image = Image.new("RGBA", (len(arrangement[0]) * size, len(arrangement) * size))
    for y, row in enumerate(arrangement):
        for x, variant in enumerate(row):
            image.paste(cells[variant], (x * size, y * size))
    return image


def compare(legacy_only=False):
    width, height = (1080, 780) if legacy_only else (1240, 1850)
    board = Image.new("RGBA", (width, height), BG)
    title(board, 23, 14, "MERCHANT'S MILE / TERRAIN", 27, bold=True)
    subtitle = "Original tile references / 4x" if legacy_only else "Original 16 px at 4.5x  /  New 24 px at 3x"
    title(board, 24, 46, subtitle, 15, MUTED)
    for i, name in enumerate(GROUNDS + OBJECTS):
        if legacy_only:
            x, y = 24 + i % 3 * 351, 76 + i // 3 * 77
            tile_width, tile_height = 64, 64
        else:
            x, y = 24 + i % 2 * 610, 82 + i // 2 * 126
            tile_width, tile_height = 72, 72
        title(board, x, y, name.replace("_", " "), 17, bold=True)
        if name == "ford":
            title(board, x + 61, y + 1, "(legacy engine fallback)", 13, MUTED)
        for j, legacy in enumerate((True,) if legacy_only else (True, False)):
            path = path_for(name, legacy)
            if not path.exists():
                continue
            for k, cell in enumerate(read_strip(path, 16 if legacy else 24)):
                px = x + k * tile_width + j * 300
                py = y + (18 if legacy_only else 26)
                board.paste(PANEL, (px, py, px + tile_width, py + tile_height))
                paste_scale(board, cell, (px, py), (tile_width, tile_height))
    out = WORK / "reference.png" if legacy_only else HD / "contact_sheet_run1.png"
    board.convert("RGB").save(out)


def review(source, folder):
    folder.mkdir(exist_ok=True)
    mixed = ((0, 2, 3), (1, 3, 0), (2, 0, 1))
    # The last panel mixes variants while the other panels repeat one variant each.
    for i in range(0, len(GROUNDS), 3):
        board = Image.new("RGBA", (1480, 950), BG)
        for row, name in enumerate(GROUNDS[i:i + 3]):
            cells = read_strip(source / f"{name}.png", 24)
            y = 12 + row * 315
            title(board, 12, y, name, 19, bold=True)
            for col in range(5):
                arrangement = [[col] * 3] * 3 if col < 4 else mixed
                paste_scale(board, tiled(cells, arrangement), (12 + 292 * col, y + 24), (288, 288))
        board.convert("RGB").save(folder / f"seams_{i // 3 + 1}.png")
    ground = {name: read_strip(source / f"{name}.png", 24) for name in GROUNDS}
    underlying = {
        "cactus": ("desert_sand", "sand"),
        "glowcap": ("forest_floor", "swamp"),
        "glowcap_bare": ("forest_floor", "swamp"),
        "gem_rock": ("mountain", "forest_floor"),
        "rock": ("hills", "grass"),
    }
    for page in range(2):
        board = Image.new("RGBA", (940, 788), BG)
        for row, name in enumerate(OBJECTS[page * 6:page * 6 + 6]):
            y = 14 + row * 128
            title(board, 12, y, name, 19, bold=True)
            cells = read_strip(source / f"{name}.png", 24)
            for col, base in enumerate(underlying.get(name, ("grass", "forest_floor"))):
                for variant, (cell, below) in enumerate(zip(cells, ground[base])):
                    combined = composite(cell, below)
                    paste_scale(board, combined, (12 + col * 408 + variant * 97, y + 24), (96, 96))
                    paste_scale(board, combined, (824 + variant * 26, y + 24 + col * 28), (24, 24))
        board.convert("RGB").save(folder / f"objects_{page + 1}.png")
    for i in range(0, len(GROUNDS), 8):
        board = Image.new("RGBA", (920, 660), BG)
        for j, name in enumerate(GROUNDS[i:i + 8]):
            x, y = 12 + j % 4 * 228, 12 + j // 4 * 324
            title(board, x, y, name, 16, bold=True)
            sample = tiled(ground[name], mixed)
            paste_scale(board, sample, (x, y + 22), (216, 216))
            paste_scale(board, sample, (x, y + 242), (72, 72))
        board.convert("RGB").save(folder / f"game_scale_{i // 8 + 1}.png")


if __name__ == "__main__":
    if sys.argv[1:] == ["reference"]:
        compare(legacy_only=True)
    elif sys.argv[1:] == ["contact"]:
        compare()
    else:
        phase = sys.argv[1] if len(sys.argv) > 1 else "final"
        preview = WORK / phase
        source = HD / "tiles" if phase == "final" else preview
        review(source, preview)
