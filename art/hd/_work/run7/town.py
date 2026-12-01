"""Register night light and chimney outlets to the existing daytime sprites."""
import json

from PIL import Image

from ambient import PALETTE
from audit import HD, SPRITES

# Window bounds match the painted frames. "left" and "right" keep the
# opposite bank of panes dark.
WINDOWS = {
    "house": [(11, 27, 10, 12, "left")],
    "house_b": [(11, 28, 10, 12, "right")],
    "house_c": [(10, 30, 11, 9, "all"), (28, 30, 11, 9, "all")],
    "inn": [(12, 26, 9, 9, "all"),
            (44, 26, 9, 9, "all"), (12, 43, 10, 11, "all"),
            (44, 43, 10, 11, "all")],
    "tavern": [(11, 31, 10, 11, "all"),
               (46, 31, 10, 11, "all"), (62, 31, 8, 11, "all"),
               (12, 50, 12, 11, "all"), (50, 50, 12, 11, "all")],
    "trading_house": [(12, 28, 9, 10, "all")],
}
LANTERNS = {"house": (38, 28), "house_c": (35, 45),
            "inn": (39, 43), "tavern": (47, 50)}

# Warm clusters inside irregular openings. The base palette indices restrict
# each stamp to the relevant surface, including tools and frames that occlude it.
OPENINGS = {
    "house_c": (46, 37, (9, 10, 11), (
        "..cw", ".caw", "aSa.", "aw",
    )),
    "smithy": (13, 40, (23, 24, 26, 27, 7), (
        "..wccw", ".wcaacw", ".waaaacw", "waaaaSacw", "waaSaSaacw",
        "waSaSSaaaw", "waSSSSSaaw", "wSSSSSSSaw", "cSSSccSSaw", "ccScccScaw",
    )),
    "stable": (17, 19, (0, 26, 27, 20), (
        "wwww", "wcacw", "wcacw", "waaww", ".aww", "....w",
    )),
    "workshop_hall": (20, 25, (0, 18), (
        "..ww", ".wcaw", "wcSacw", "wcaacww", ".waacw", "..ww",
    )),
    "toll_booth": (11, 15, (0,), (
        ".ww.", "wcaw", "waSw",
    )),
    "forge": (7, 15, (24, 26, 7), (
        "...wcw", "..wcaaw", ".waaaacw", ".waaSaaw",
        "waaSSaaw", "waSSSSaw", "wSSccSaw", ".cSccw",
    )),
    "brewery": (22, 24, (26,), (
        "..Sa", "S..c",
    )),
    "apothecary": (9, 15, (17,), (
        "..ww", ".wcaaw", "wcSacw", ".waaacw", ".wcaaw", "..ww",
    )),
    "loom": (18, 14, (18,), (
        "..ww", ".wcaw", "wcSacw", "wcaaaw", ".wwaw",
    )),
}

BUILDINGS = (
    "house", "house_b", "house_c", "inn", "tavern", "smithy", "stable",
    "trading_house", "workshop_hall", "toll_booth", "forge", "brewery",
    "smokehouse", "apothecary", "loom",
)

ANCHORS = {
    "house": (18, 6),
    "house_b": (16, 5),
    "house_c": (47, 6),
    "inn": (45, 4),
    "tavern": (62, 5),
    "smithy": (18, 9),
    "forge": (15, 0),
    "brewery": (24, 12),
    "smokehouse": (14, 3),
}

# These ramps omit shades used by other materials in the same sprite.
RED_ROOF_ALTS = ((1, 41, 42), (36, 20, 39), (13, 34, 35))
SLATE_ROOF_ALTS = ((17, 23, 25), (17, 28, 39), (12, 13, 35))
SWAPS = {
    "house": {"roof": ((23, 25, 21), RED_ROOF_ALTS)},
    "house_b": {"roof": ((0, 3, 42), SLATE_ROOF_ALTS)},
    "house_c": {"roof": ((23, 25, 46), ((1, 41, 42), (36, 19, 39), (13, 34, 35)))},
    "inn": {"roof": ((0, 3, 42), SLATE_ROOF_ALTS)},
    "tavern": {"roof": ((23, 25, 21), RED_ROOF_ALTS)},
    "villager_a": {
        "dress": ((1, 2, 31), ((8, 9, 10), (36, 19, 39), (23, 24, 46))),
        "scarf": ((12, 13, 33, 15, 16), ((40, 3, 41, 4, 5), (17, 18, 19, 20, 22),
                                         (23, 24, 25, 46, 22))),
    },
    "villager_b": {
        "tunic": ((12, 13, 33, 14, 15), ((8, 44, 9, 45, 10), (17, 36, 18, 19, 20),
                                         (1, 2, 24, 31, 25))),
        "cap": ((40, 3, 41, 4, 42), ((17, 36, 18, 19, 20), (1, 23, 24, 25, 46),
                                     (8, 44, 9, 45, 10))),
    },
    "villager_c": {
        "overalls": ((8, 44, 9, 10), ((17, 36, 19, 20), (12, 32, 33, 15),
                                      (1, 2, 31, 25))),
    },
}

GLASS = (8, 45, 11, 26, 22)
WARM = dict(w=21, c=22, a=26, S=27)


def paint_opening(base, overlay, x, y, rows, accepted):
    colors = {PALETTE[index] for index in accepted}
    for dy, row in enumerate(rows):
        for dx, key in enumerate(row):
            xy = x + dx, y + dy
            if key != "." and base.getpixel(xy) in colors:
                overlay.putpixel(xy, PALETTE[WARM[key]])


def window(base, overlay, x, y, width, height, bank):
    glass = {PALETTE[index] for index in GLASS}
    for dy in range(2, height - 2):
        for dx in range(2, width - 2):
            if (bank == "left" and dx >= width // 2
                    or bank == "right" and dx <= width // 2):
                continue
            xy = x + dx, y + dy
            if base.getpixel(xy) not in glass:
                continue
            if dy == 2:
                color = 22
            elif dy == height - 3:
                color = 21
            else:
                color = 27 if dx % 4 == 2 else 26
            overlay.putpixel(xy, PALETTE[color])


def make_overlay(name, base):
    overlay = Image.new("RGBA", base.size)
    for bounds in WINDOWS.get(name, ()):
        window(base, overlay, *bounds)
    if name in LANTERNS:
        x, y = LANTERNS[name]
        paint_opening(base, overlay, x + 1, y + 4, ("cS.a", "SS.a", "aa.w"), (7, 26))
    if name in OPENINGS:
        x, y, accepted, rows = OPENINGS[name]
        paint_opening(base, overlay, x, y, rows, accepted)
    return overlay


def hex_color(index):
    return "#{:02X}{:02X}{:02X}".format(*PALETTE[index][:3])


def write_json(name, data):
    (HD / name).write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")


def draw_town():
    for name in BUILDINGS:
        with Image.open(SPRITES / f"{name}.png") as base:
            make_overlay(name, base).save(SPRITES / f"{name}_night.png")
    write_json("anchors.json", {name: {"chimneys": [list(point)]}
                                for name, point in ANCHORS.items()})
    write_json("swaps.json", {
        name: {part: {"from": [hex_color(index) for index in source],
                      "to": [[hex_color(index) for index in ramp] for ramp in alternatives]}
               for part, (source, alternatives) in parts.items()}
        for name, parts in SWAPS.items()
    })


if __name__ == "__main__":
    draw_town()
