"""Measure which existing palette entries are exclusive to roofs and clothing."""
from pathlib import Path
import sys

from PIL import Image, ImageDraw

WORK = Path(__file__).resolve().parent
HD = WORK.parents[1]
SPRITES = HD / "sprites"
ROOFS = ("house", "house_b", "house_c", "inn", "tavern")
VILLAGERS = ("villager_a", "villager_b", "villager_c")


def roof_masks():
    sys.path.insert(0, str(WORK.parent / "run3"))
    import buildings
    import pixels

    originals = {name: getattr(buildings, name) for name in ("hip", "gable")}
    palette = pixels.COLORS
    sentinel = (255, 0, 255, 255)

    def mark_roof(draw_roof):
        def marked(sprite, *args, **kwargs):
            ramp = args[-1]
            pixels.COLORS = [sentinel if i in ramp else color
                             for i, color in enumerate(palette)]
            try:
                draw_roof(sprite, *args, **kwargs)
            finally:
                pixels.COLORS = palette
        return marked

    try:
        for name in ROOFS:
            with Image.open(SPRITES / f"{name}.png") as base:
                assert buildings.BUILDINGS[name]().image.tobytes() == base.tobytes(), name
        for name, draw_roof in originals.items():
            setattr(buildings, name, mark_roof(draw_roof))
        return {name: [pixel == sentinel for pixel in
                       buildings.BUILDINGS[name]().image.getdata()] for name in ROOFS}
    finally:
        for name, draw_roof in originals.items():
            setattr(buildings, name, draw_roof)
        sys.path.pop(0)


def villager_masks():
    sys.path.insert(0, str(WORK.parent / "run2"))
    import draw

    original = draw.stamp
    original_shin = draw.shin
    original_stroke = draw.stroke
    sentinel = (255, 0, 255, 255)
    head_sentinel = (0, 255, 255, 255)

    def stamp(image, x, y, pattern, colors):
        original(image, x, y, pattern, colors)
        cloth = colors is not None and "V" in colors
        key = "osmlh" if colors is not None and "l" in colors else ""
        if cloth and pattern in (draw.FRONTS["villager_a"], draw.BACKS["villager_a"]):
            key += "rg"
        marker = sentinel if cloth else head_sentinel
        for dy, row in enumerate(pattern.split()):
            for dx, char in enumerate(row):
                if char in key and char in colors and 0 <= x+dx < 18 and 0 <= y+dy < 24:
                    image.putpixel((x+dx, y+dy), marker)

    def shin(image, hip, x, y, face, colors, far=False):
        def stroke(target, coords, color, width=1):
            ImageDraw.Draw(target).line(coords, fill=sentinel, width=width)

        if far:
            original_shin(image, hip, x, y, face, colors, far=True)
            return
        draw.stroke = stroke
        try:
            original_shin(image, hip, x, y, face, colors)
        finally:
            draw.stroke = original_stroke

    try:
        masks = {}
        for name in VILLAGERS:
            with Image.open(SPRITES / f"{name}_walk.png") as sheet:
                assert render_walk(draw, name).tobytes() == sheet.tobytes(), name
        draw.stamp = stamp
        draw.shin = shin
        for name in VILLAGERS:
            masks[name] = list(render_walk(draw, name).getdata())
        return masks, sentinel, head_sentinel
    finally:
        draw.stamp = original
        draw.shin = original_shin
        sys.path.pop(0)


def render_walk(draw, name):
    poses = Image.new("RGBA", (144, 96))
    for row in range(4):
        for col in range(8):
            poses.paste(draw.person(name, row, col), (col * 18, row * 24))
    return poses


if __name__ == "__main__":
    palette = list(Image.open(HD / "palette.png").convert("RGBA").getdata())
    for name, mask in roof_masks().items():
        base = list(Image.open(SPRITES / f"{name}.png").getdata())
        roof = {palette.index(p) for p, marked in zip(base, mask) if marked}
        outside = {palette.index(p) for p, marked in zip(base, mask)
                   if not marked and p[3] == 255}
        print(name, "roof", sorted(roof), "shared", sorted(roof & outside))
    masks, cloth, head = villager_masks()
    for name, mask in masks.items():
        base = list(Image.open(SPRITES / f"{name}_walk.png").getdata())
        for part, marker in (("cloth", cloth), ("head", head)):
            inside = {palette.index(p) for p, m in zip(base, mask) if m == marker}
            outside = {palette.index(p) for p, m in zip(base, mask)
                       if m != marker and p[3] == 255}
            print(name, part, sorted(inside), "shared", sorted(inside & outside))
