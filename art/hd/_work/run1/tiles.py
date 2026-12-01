from pathlib import Path

from PIL import Image, ImageDraw

WORK = Path(__file__).resolve().parent
HD = WORK.parents[1]
ART = HD.parent
SIZE = 24
PALETTE = list(Image.open(HD / "palette.png").convert("RGBA").getdata())
OBJECTS = (
    "tall_grass", "flowers", "tree", "rock", "cactus", "berry_bush",
    "berry_bush_bare", "herb_patch", "herb_patch_bare", "glowcap",
    "glowcap_bare", "gem_rock",
)
GROUNDS = (
    "road", "street", "town_floor", "grass", "forest_floor", "hills",
    "sand", "desert_sand", "swamp", "mountain", "deep_water", "water",
    "bog_water", "ford", "bridge",
)
class Tile:
    def __init__(self, color=None):
        self.image = Image.new("RGBA", (SIZE, SIZE), PALETTE[color] if color is not None else (0, 0, 0, 0))
        self.draw = ImageDraw.Draw(self.image)

    def poly(self, color, points):
        self.draw.polygon(points, fill=PALETTE[color])

    def line(self, color, *points):
        self.draw.line(points, fill=PALETTE[color])

    def bar(self, color, x, y, length):
        self.draw.line((x, y, x + length - 1, y), fill=PALETTE[color])

    def rect(self, color, x, y, w, h):
        self.draw.rectangle((x, y, x + w - 1, y + h - 1), fill=PALETTE[color])

    def dot(self, color, x, y):
        self.draw.point((x, y), fill=PALETTE[color])

    def stamp(self, x, y, colors, *rows):
        """Put down a hand-drawn palette grid. Dots leave the layer underneath visible."""
        for dy, row in enumerate(rows):
            for dx, pixel in enumerate(row):
                if pixel != ".":
                    self.dot(colors[pixel], x + dx, y + dy)

    def shadow(self, x, y, w, h=4):
        rgb = PALETTE[0][:3]
        self.draw.ellipse((x, y, x + w - 1, y + h - 1), fill=(*rgb, 64))
        if w >= 6 and h >= 3:
            self.draw.ellipse((x + 2, y + 1, x + w - 3, y + h - 2), fill=(*rgb, 88))


def strip(variants):
    result = Image.new("RGBA", (SIZE * 4, SIZE))
    for index, tile in enumerate(variants):
        result.paste(tile.image, (index * SIZE, 0))
    return result


def read_strip(path, cell_size):
    with Image.open(path) as source:
        sheet = source.convert("RGBA")
    return [sheet.crop((x, 0, x + cell_size, cell_size)) for x in range(0, sheet.width, cell_size)]


def composite(object_cell, ground):
    result = ground.copy()
    result.alpha_composite(object_cell)
    return result
