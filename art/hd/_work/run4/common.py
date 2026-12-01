from pathlib import Path
from PIL import Image, ImageDraw

WORK = Path(__file__).resolve().parent
HD = WORK.parents[1]
ART = HD.parent
PALETTE = list(Image.open(HD / "palette.png").convert("RGBA").getdata())

SIZES = {
    "tree_large": (144, 60), "pine": (108, 60), "boulder": (144, 33),
    "crag": (120, 72), "ruin": (42, 54), "shrine": (24, 36),
    "wreck": (42, 27), "wreck_searched": (42, 27),
    "abandoned_camp": (36, 27), "abandoned_camp_searched": (36, 27),
    "campfire": (21, 18), "campfire_out": (21, 18), "tent": (33, 27),
    "chest": (21, 18), "palisade": (24, 30), "stone_wall": (24, 27),
    "forge": (30, 27), "loom": (27, 24), "brewery": (30, 27),
    "smokehouse": (27, 27), "apothecary": (27, 27),
    "pack_mule": (21, 18), "pack_mule_walk": (126, 72),
    "camel": (24, 24), "camel_walk": (144, 96),
    "hand_cart": (21, 15), "hand_cart_walk": (84, 60),
    "ox_wagon": (33, 24), "ox_wagon_walk": (198, 96),
}
VARIANTS = {"tree_large": 3, "pine": 3, "boulder": 3, "crag": 2}
WALKS = {"pack_mule": 6, "camel": 6, "hand_cart": 4, "ox_wagon": 6}


class Cel:
    def __init__(self, size):
        self.image = Image.new("RGBA", size)
        self.draw = ImageDraw.Draw(self.image)

    def poly(self, color, *points):
        self.draw.polygon(points, fill=PALETTE[color] if color is not None else (0, 0, 0, 0))

    def line(self, color, *points, width=1):
        self.draw.line(points, fill=PALETTE[color], width=width)

    def rect(self, color, x, y, right, bottom):
        self.draw.rectangle((x, y, right, bottom), fill=PALETTE[color])

    def dot(self, color, x, y):
        self.draw.point((x, y), fill=PALETTE[color])

    def shadow(self, x, y, rx, ry=2):
        ink = PALETTE[0][:3]
        self.draw.ellipse((x-rx, y-ry, x+rx, y+ry), fill=(*ink, 62))
        self.draw.ellipse((x-rx+2, y-ry+1, x+rx-2, y+ry), fill=(*ink, 85))


def save(name, image):
    if isinstance(image, Cel):
        image = image.image
    assert image.size == SIZES[name], (name, image.size)
    image.save(HD / "sprites" / (name + ".png"))


def strip(name, cels):
    sheet = Image.new("RGBA", SIZES[name])
    offset = 0
    for cel in cels:
        sheet.paste(cel.image, (offset, 0))
        offset += cel.image.width
    assert offset == sheet.width
    save(name, sheet)

