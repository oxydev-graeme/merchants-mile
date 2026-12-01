"""Check every run 5 decal against the brief and the documented HD palette."""

import re
from itertools import product
from pathlib import Path

from PIL import Image, ImageColor

HD = Path(__file__).resolve().parents[2]
EXPECTED = """
road_crack road_puddle hoofprints road_pebbles ruts_h ruts_v
cobble_crack cobble_moss cobble_stain cobble_missing
clover molehill grass_pebbles daisy_specks fairy_ring
fallen_leaves twigs toadstools pinecones scree dry_crack
""".split()
TILE = 24
COUNT = 4
MAX_OPAQUE = int(TILE * TILE * 0.30)


def verify_ruts(name, cells):
    if name == "ruts_v":
        cells = [cell.transpose(Image.Transpose.TRANSPOSE) for cell in cells]

    for i, cell in enumerate(cells, start=1):
        for y in range(TILE):
            row = cell.crop((0, y, TILE, y + 1)).getchannel("A")
            if y in (7, 16):
                assert row.getextrema() == (255, 255), f"{name} variant {i} has a broken rut at {y}"
            elif y not in (6, 8, 15, 17):
                assert row.getbbox() is None, f"{name} variant {i} strays outside the ruts at {y}"
    for a, b in product(cells, repeat=2):
        end = a.crop((TILE - 1, 0, TILE, TILE))
        start = b.crop((0, 0, 1, TILE))
        assert end.tobytes() == start.tobytes(), f"{name} mismatched join"


def verify(path, allowed):
    name = path.stem.removeprefix("decal_")
    with Image.open(path) as strip:
        assert strip.format == "PNG", f"{name} has format {strip.format}"
        assert strip.mode == "RGBA", f"{name} has mode {strip.mode}"
        assert strip.size == (COUNT * TILE, TILE), f"{name} has size {strip.size}"
        assert strip.n_frames == 1, f"{name} should be a static strip"
        cells = [strip.crop((i * TILE, 0, (i + 1) * TILE, TILE)) for i in range(COUNT)]

    for i, cell in enumerate(cells, start=1):
        pixels = list(cell.getdata())
        assert {p[3] for p in pixels} == {0, 255}, f"{name} variant {i} has invalid alpha or an empty cell"
        ink = [p[:3] for p in pixels if p[3] == 255]
        assert set(ink) <= allowed, f"{name} variant {i} has off-palette colours"
        assert len(ink) <= MAX_OPAQUE, f"{name} variant {i} covers {len(ink)} pixels"
        x0, y0, x1, y1 = cell.getchannel("A").getbbox()
        if name != "ruts_h":
            assert 2 <= x0 < x1 <= TILE - 2, f"{name} variant {i} crosses the horizontal margin"
        if name != "ruts_v":
            assert 2 <= y0 < y1 <= TILE - 2, f"{name} variant {i} crosses the vertical margin"
    masks = [cell.getchannel("A") for cell in cells]
    bounds = [mask.getbbox() for mask in masks]
    cropped = [mask.crop(box) for mask, box in zip(masks, bounds)]
    assert len({(mask.size, mask.tobytes()) for mask in cropped}) == COUNT, f"{name} repeats a silhouette"
    if name.startswith("ruts_"):
        verify_ruts(name, cells)
    else:
        assert len({mask.size for mask in cropped}) == COUNT, f"{name} repeats a detail size"
        assert len({(x0, y0) for x0, y0, _, _ in bounds}) == COUNT, f"{name} repeats a detail origin"


def main():
    palette = (HD / "PALETTE.md").read_text(encoding="utf-8")
    allowed = {ImageColor.getrgb(color) for color in re.findall(r"`(#[0-9A-Fa-f]{6})`", palette)}
    assert len(allowed) == 48, f"Expected 48 documented colours, found {len(allowed)}"
    for name in EXPECTED:
        verify(HD / "tiles" / f"decal_{name}.png", allowed)
    print(f"Verified {len(EXPECTED)} decal PNGs and {len(EXPECTED) * COUNT} variants, including every rut join.")


if __name__ == "__main__":
    main()
