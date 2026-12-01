"""Check all run 7 assets and the metadata that drives the engine."""
import json
import re

from PIL import Image

from ambient import PALETTE
from audit import HD, SPRITES, WORK, roof_masks, villager_masks
from town import ANCHORS, make_overlay

NIGHT_SIZES = {
    "house": (48, 48), "house_b": (48, 48), "house_c": (60, 60),
    "inn": (72, 60), "tavern": (84, 66), "smithy": (60, 60),
    "stable": (60, 60), "trading_house": (48, 48), "workshop_hall": (48, 48),
    "toll_booth": (24, 30), "forge": (30, 27), "brewery": (30, 27),
    "smokehouse": (27, 27), "apothecary": (27, 27), "loom": (27, 24),
}
SHEET_LAYOUTS = {
    "bird_sparrow": (9, 4, 3), "bird_crow": (12, 4, 3), "bird_gull": (12, 4, 3),
    "leaf_fall": (6, 4, 4), "smoke_puff": (12, 6, 1), "butterfly": (6, 4, 2),
}
PARTS = {
    "house": {"roof"}, "house_b": {"roof"}, "house_c": {"roof"},
    "inn": {"roof"}, "tavern": {"roof"}, "villager_a": {"dress", "scarf"},
    "villager_b": {"tunic", "cap"}, "villager_c": {"overalls"},
}
HEX_PALETTE = set(re.findall(r"`(#[0-9A-F]{6})`", (HD / "PALETTE.md").read_text(encoding="utf-8")))
OPAQUE = {tuple(bytes.fromhex(value[1:])) + (255,) for value in HEX_PALETTE}
WARM = {PALETTE[index] for index in (21, 22, 26, 27)}
CLEAR = (0, 0, 0, 0)


def read_asset(name, size):
    with Image.open(SPRITES / f"{name}.png") as image:
        assert image.format == "PNG" and image.mode == "RGBA", name
        assert image.size == size and all(axis % 3 == 0 for axis in size), name
        assert set(image.getdata()) <= OPAQUE | {CLEAR}, (name, "palette or transparency")
        assert CLEAR in set(image.getdata()), (name, "missing transparent pixels")
        return image.copy()


def verify_night():
    for name, size in NIGHT_SIZES.items():
        overlay = read_asset(f"{name}_night", size)
        with Image.open(SPRITES / f"{name}.png") as base:
            assert base.size == overlay.size, name
            assert all(under[3] == 255 for under, over in zip(base.getdata(), overlay.getdata())
                       if over[3] == 255), (name, "overlay leaks beyond opaque base")
            assert make_overlay(name, base).tobytes() == overlay.tobytes(), (name, "light placement")
        assert set(overlay.getdata()) <= WARM | {CLEAR}, (name, "wrong lamp palette")
        assert bool(overlay.getbbox()) == (name != "smokehouse"), (name, "unexpected emission")


def verify_sheets():
    count = 0
    for name, (side, cols, rows) in SHEET_LAYOUTS.items():
        sheet = read_asset(name, (side * cols, side * rows))
        cels = []
        for row in range(rows):
            for col in range(cols):
                cel = sheet.crop((col * side, row * side, (col + 1) * side, (row + 1) * side))
                assert cel.getbbox() and CLEAR in set(cel.getdata()), (name, row, col)
                cels.append(cel.tobytes())
        assert len(set(cels)) == cols * rows, (name, "repeated frame")
        count += len(cels)
    return count


def verify_anchors():
    anchors = json.loads((HD / "anchors.json").read_text())
    assert anchors.keys() == ANCHORS.keys()
    for name, record in anchors.items():
        assert record.keys() == {"chimneys"}, name
        assert len(record["chimneys"]) == 1, name
        x, y = record["chimneys"][0]
        w, h = NIGHT_SIZES[name]
        assert type(x) is int and type(y) is int and 0 <= x < w and 0 <= y < h, name
        assert (x, y) == ANCHORS[name], (name, "chimney origin")
        with Image.open(SPRITES / f"{name}.png") as base:
            assert base.getpixel((x, y))[3] == 255, (name, "anchor outside chimney or outlet")


def verify_swaps():
    swaps = json.loads((HD / "swaps.json").read_text())
    assert swaps.keys() == PARTS.keys()
    roofs = roof_masks()
    people, cloth, head = villager_masks()
    for name, parts in swaps.items():
        assert parts.keys() == PARTS[name], name
        with Image.open(SPRITES / f"{name}.png") as base:
            static = base.copy()
        if name in people:
            with Image.open(SPRITES / f"{name}_walk.png") as sheet:
                assert static.tobytes() == sheet.crop((0, 0, 18, 24)).tobytes(), name
                pixels = list(sheet.getdata())
        else:
            pixels = list(static.getdata())
        used = set()
        for part, swap in parts.items():
            assert swap.keys() == {"from", "to"}, (name, part)
            source, alternatives = swap["from"], swap["to"]
            assert len(source) >= 2 and len(set(source)) == len(source), (name, part)
            assert 2 <= len(alternatives) <= 3, (name, part)
            assert len({tuple(ramp) for ramp in alternatives}) == len(alternatives), (name, part)
            assert not used.intersection(source), (name, part, "overlapping source ramps")
            used.update(source)
            for ramp in [source, *alternatives]:
                assert len(ramp) == len(source) and set(ramp) <= HEX_PALETTE, (name, part, ramp)
                assert len(set(ramp)) == len(ramp), (name, part, ramp)
                lumas = [sum(value * weight for value, weight in
                             zip(bytes.fromhex(color[1:]), (2126, 7152, 722)))
                         for color in ramp]
                assert lumas == sorted(lumas), (name, part, "ramp is out of shade order", ramp)
            src = {tuple(bytes.fromhex(hex_color[1:])) + (255,) for hex_color in source}
            assert src <= set(static.getdata()), (name, part, "source absent from static pose")
            if part == "roof":
                mask = roofs[name]
            else:
                marker = head if part in ("scarf", "cap") else cloth
                mask = [pixel == marker for pixel in people[name]]
            assert all(inside for pixel, inside in zip(pixels, mask) if pixel in src), (
                name, part, "source colour leaks outside its part")
        for part, swap in parts.items():
            other_sources = used - set(swap["from"])
            for ramp in swap["to"]:
                assert not other_sources.intersection(ramp), (name, part, "recolours another part")


def verify_reviews():
    for path in (HD / "contact_sheet_run7.png", *(WORK / f"review_{part}_4x.png"
                                                 for part in ("night", "swaps", "ambient"))):
        with Image.open(path) as sheet:
            assert sheet.format == "PNG" and sheet.mode == "RGBA", path
            assert sheet.getextrema()[3] == (255, 255), (path, "partially cropped composite")


def main():
    assert len(HEX_PALETTE) == 48 and set(PALETTE) == OPAQUE
    verify_night()
    frames = verify_sheets()
    verify_anchors()
    verify_swaps()
    verify_reviews()
    print(f"Verified {len(NIGHT_SIZES)} night overlays, {len(SHEET_LAYOUTS)} ambient sheets "
          f"({frames} frames), {len(ANCHORS)} outlets, {len(PARTS)} swap entries and four proofs.")


if __name__ == "__main__":
    main()
