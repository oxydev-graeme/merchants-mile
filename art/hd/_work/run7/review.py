"""Build contextual proof sheets at the requested 3x and review scale 4x."""
import json

from PIL import Image, ImageDraw, ImageFont

from ambient import LAYOUT, PALETTE
from audit import HD, SPRITES, WORK
from town import BUILDINGS

NEAREST = Image.Resampling.NEAREST
BG = PALETTE[0]
PANEL = PALETTE[40]
TITLE = PALETTE[7]
TEXT = PALETTE[6]
SUBTLE = PALETTE[5]
ACCENT = PALETTE[27]


def sprite(name):
    return Image.open(SPRITES / f"{name}.png").convert("RGBA")


def terrain(name, size):
    with Image.open(HD / "tiles" / f"{name}.png") as strip:
        result = Image.new("RGBA", size)
        for y in range(0, size[1], 24):
            for x in range(0, size[0], 24):
                index = (x // 12 + y // 24) % 4
                result.paste(strip.crop((24 * index, 0, 24 * (index + 1), 24)), (x, y))
    return result


def shade(image):
    return Image.blend(image, Image.new("RGBA", image.size, (22, 28, 47, 255)), 0.63)


def text(canvas, xy, words, size=14, fill=TEXT):
    ImageDraw.Draw(canvas).text(xy, words, fill=fill, font=ImageFont.load_default(size))


def paste(canvas, image, xy, scale):
    canvas.paste(image.resize((image.width * scale, image.height * scale), NEAREST), xy)


def body(width, height, name, description):
    canvas = Image.new("RGBA", (width, height), BG)
    text(canvas, (20, 13), name, 23, TITLE)
    text(canvas, (20, 44), description, 14, SUBTLE)
    return canvas


def building_context(name, anchors):
    base = sprite(name)
    scene = terrain("street" if name != "toll_booth" else "bridge", (92, 78))
    origin = (scene.width // 2 - base.width // 2, 73 - base.height)
    scene.alpha_composite(base, origin)
    scene = shade(scene)
    scene.alpha_composite(sprite(f"{name}_night"), origin)
    if name in anchors:
        x, y = anchors[name]["chimneys"][0]
        x, y = x + origin[0], y + origin[1]
        ImageDraw.Draw(scene).line((x, y - 5, x, y - 2), fill=PALETTE[11])
    return scene


def buildings(scale, width):
    anchors = json.loads((HD / "anchors.json").read_text())
    columns = 4
    gap = 8
    card_w, card_h = 92 * scale, 78 * scale + 24
    height = 78 + 4 * (card_h + gap)
    canvas = body(width, height, "Night windows & chimney outlets",
                  "Dusk composite. A teal tick sits just above each smoke outlet.")
    for index, name in enumerate(BUILDINGS):
        x = 20 + index % columns * (card_w + gap)
        y = 70 + index // columns * (card_h + gap)
        ImageDraw.Draw(canvas).rectangle((x, y, x + card_w - 1, y + card_h - 1),
                                         fill=PANEL)
        text(canvas, (x + 8, y + 3), name)
        paste(canvas, building_context(name, anchors), (x, y + 24), scale)
    return canvas


def recolor(base, part, index):
    source = part["from"]
    target = part["to"][index]
    mapping = {
        tuple(bytes.fromhex(before[1:])) + (255,): tuple(bytes.fromhex(after[1:])) + (255,)
        for before, after in zip(source, target)
    }
    changed = Image.new("RGBA", base.size)
    changed.putdata([mapping.get(pixel, pixel) for pixel in base.getdata()])
    return changed


def variants(scale, width):
    swaps = json.loads((HD / "swaps.json").read_text())
    roof_ids = [name for name, parts in swaps.items() if "roof" in parts]
    people = [(name, part) for name, parts in swaps.items() for part in parts if part != "roof"]
    gutter = 5
    roof_scene = (88, 70)
    people_scene = (26, 28)
    roof_row = roof_scene[1] * scale + 25
    people_row = people_scene[1] * scale + 25
    people_y = 69 + len(roof_ids) * roof_row + 18
    canvas = body(width, people_y + 3 * people_row + 20, "Roof & garment recolours",
                  "Original at left, followed by each ramp in swaps.json order.")
    for row, name in enumerate(roof_ids):
        y = 69 + row * roof_row
        base = sprite(name)
        part = swaps[name]["roof"]
        text(canvas, (20, y), f"{name} / roof")
        for col, pose in enumerate([base] + [recolor(base, part, i) for i in range(len(part["to"]))]):
            scene = terrain("street", roof_scene)
            scene.alpha_composite(pose, ((scene.width - pose.width) // 2, scene.height - pose.height))
            paste(canvas, scene, (20 + col * (scene.width * scale + gutter), y + 19), scale)
    group_w = 4 * (people_scene[0] * scale + gutter) + 16
    for index, (name, key) in enumerate(people):
        x = 20 + index % 2 * group_w
        y = people_y + index // 2 * people_row
        text(canvas, (x, y), f"{name} / {key}")
        base = sprite(name)
        part = swaps[name][key]
        for col, pose in enumerate([base] + [recolor(base, part, i) for i in range(len(part["to"]))]):
            scene = terrain("town_floor", people_scene)
            scene.alpha_composite(pose, ((scene.width - pose.width) // 2, scene.height - pose.height - 2))
            paste(canvas, scene, (x + col * (scene.width * scale + gutter), y + 19), scale)
    return canvas


def ambient_context(name, frame, row):
    if name == "smoke_puff":
        scene = terrain("street", (48, 52))
        scene.alpha_composite(sprite("house_b"), (0, 15), (0, 0, 48, 37))
        scene.alpha_composite(frame, (10, 9))
        return scene
    ground = {
        "bird_sparrow": "town_floor",
        "bird_crow": "road",
        "bird_gull": "sand",
        "leaf_fall": "forest_floor",
        "butterfly": "grass",
    }[name]
    scene = terrain(ground, (37, 20))
    if name == "bird_gull":
        scene.paste(terrain("water", (37, 6 if row != 2 else 20)), (0, 0))
    if name == "butterfly":
        with Image.open(HD / "tiles" / "flowers.png") as flowers:
            scene.alpha_composite(flowers.crop((0, 8, 24, 24)), (1, 4))
    x = 22 if name == "butterfly" else (scene.width - frame.width) // 2
    scene.alpha_composite(frame, (x, 4 if row == 2 else 5))
    return scene


def ambient(scale, width):
    row_names = {
        "leaf_fall": ("Green", "Yellow", "Orange", "Brown"),
        "butterfly": ("White", "Orange"),
        "smoke_puff": ("Rise",),
    }
    height = 83 + 4 * 29 + 8 * (20 * scale + 5) + 52 * scale + 5
    canvas = body(width, height,
                  "Birds, falling leaves, smoke & butterflies",
                  "All animation cels in engine order, read left to right.")

    def strip(name, x, y):
        side, cols, rows = LAYOUT[name]
        sheet = sprite(name)
        text(canvas, (x, y), name, fill=ACCENT)
        y += 21
        states = row_names.get(name, ("Idle / peck", "Hop", "Flight"))
        for row in range(rows):
            text(canvas, (x, y + 10), states[row])
            for col in range(cols):
                box = (col * side, row * side, (col + 1) * side, (row + 1) * side)
                scene = ambient_context(name, sheet.crop(box), row)
                paste(canvas, scene, (x + 83 + col * (scene.width * scale + 5), y), scale)
            y += scene.height * scale + 5
        return y + 8

    left = 71
    for name in ("bird_sparrow", "bird_gull", "butterfly"):
        left = strip(name, 20, left)
    right = 71
    for name in ("bird_crow", "leaf_fall"):
        right = strip(name, width // 2 + 5, right)
    strip("smoke_puff", 20, max(left, right))
    return canvas


def make_previews():
    sections = (("night", buildings), ("swaps", variants), ("ambient", ambient))
    for name, render in sections:
        render(4, 1590).save(WORK / f"review_{name}_4x.png")
    width = 1170
    panels = [render(3, width) for _, render in sections]
    canvas = body(width, 83 + sum(panel.height for panel in panels),
                  "Merchant's Mile / HD run 7", "Town life & ambient art at 3x")
    y = 73
    for panel in panels:
        canvas.paste(panel, (0, y))
        y += panel.height
    canvas.save(HD / "contact_sheet_run7.png")


if __name__ == "__main__":
    make_previews()
