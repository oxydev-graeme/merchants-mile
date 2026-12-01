"""Render the run 5 decals as native-resolution RGBA strips."""

from pathlib import Path
from textwrap import dedent

from PIL import Image

import roads
import wilds

WORK = Path(__file__).resolve().parent
HD = WORK.parent.parent
TILES = HD / "tiles"
TILE = 24
PALETTE = list(Image.open(HD / "palette.png").convert("RGBA").getdata())

# Each lane uses the same two core rows in all variants. The outer shoulder
# breaks into short runs of grit. The ends of all three rows are fixed.
RUT_RAMP = (38, 20, 19, 39)
RUT_TEXTURE = (
    ("..33...3......33........", "001000100000100000210000", ".011000..111000..100000."),
    (".....33......3......3...", "000210000100002100010000", ".01000.110000..11000000."),
    ("..3.......33....33......", "000000120000010000001000", ".0100..10000..110001000."),
    ("....3...3.....3.........", "001000000120000010000000", ".010000..1001000..01000."),
)


def ruts(vertical):
    frames = []
    for index, top in enumerate(RUT_TEXTURE):
        bottom = RUT_TEXTURE[(index + (2 if vertical else 1)) % 4]
        frames.append([
            (0, 6, RUT_RAMP, "\n".join(top)),
            (0, 15, RUT_RAMP, "\n".join(bottom)),
        ])
    return tuple(frames)


# The secondary grounds also get every variant in the contextual review.
DECALS = {
    "road_crack": (("road",), roads.ROAD_CRACK),
    "road_puddle": (("road",), roads.ROAD_PUDDLE),
    "hoofprints": (("road",), roads.HOOFPRINTS),
    "road_pebbles": (("road",), roads.ROAD_PEBBLES),
    "ruts_h": (("road",), ruts(False)),
    "ruts_v": (("road",), ruts(True)),
    "cobble_crack": (("street", "town_floor"), roads.COBBLE_CRACK),
    "cobble_moss": (("street", "town_floor"), roads.COBBLE_MOSS),
    "cobble_stain": (("street", "town_floor"), roads.COBBLE_STAIN),
    "cobble_missing": (("street", "town_floor"), roads.COBBLE_MISSING),
    "clover": (("grass",), wilds.CLOVER_PATCH),
    "molehill": (("grass",), wilds.MOLEHILL),
    "grass_pebbles": (("grass",), wilds.GRASS_PEBBLES),
    "daisy_specks": (("grass",), wilds.DAISY_SPECKS),
    "fairy_ring": (("grass", "forest_floor"), wilds.FAIRY_RING),
    "fallen_leaves": (("forest_floor",), wilds.FALLEN_LEAVES),
    "twigs": (("forest_floor",), wilds.TWIGS),
    "toadstools": (("forest_floor",), wilds.TOADSTOOLS),
    "pinecones": (("forest_floor",), wilds.PINECONES),
    "scree": (("hills", "mountain"), wilds.SCREE),
    "dry_crack": (("hills",), wilds.DRY_CRACK),
}


def draw_frame(stamps):
    frame = Image.new("RGBA", (TILE, TILE))
    for x, y, ramp, cluster in stamps:
        for dy, row in enumerate(dedent(cluster).strip().splitlines()):
            for dx, shade in enumerate(row):
                if shade != ".":
                    frame.putpixel((x + dx, y + dy), PALETTE[ramp[int(shade, 16)]])
    return frame


def main():
    for name, (_, variants) in DECALS.items():
        sheet = Image.new("RGBA", (TILE * len(variants), TILE))
        for index, stamps in enumerate(variants):
            frame = draw_frame(stamps)
            if name == "ruts_v":
                frame = frame.transpose(Image.Transpose.TRANSPOSE)
            sheet.paste(frame, (index * TILE, 0))
        sheet.save(TILES / f"decal_{name}.png")


if __name__ == "__main__":
    main()
