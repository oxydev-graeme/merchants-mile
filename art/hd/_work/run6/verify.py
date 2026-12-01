"""Check the delivered PNGs against the run 6 engine contract."""

import re
from itertools import product
from pathlib import Path

from PIL import Image


HD = Path(__file__).resolve().parents[2]
DECALS = (
    "shells", "driftwood", "seaweed", "bones", "desert_scrub", "cracked_earth",
    "swamp_puddle", "reed_stubs", "rotting_log", "lily_pads", "bog_bubbles",
    "water_weed", "rock_crack",
)
RAIL_BOXES = {
    "w": (0, 0, 6, 24),
    "e": (18, 0, 24, 24),
    "n": (0, 0, 24, 10),
    "s": (0, 13, 24, 24),
}
INK = (38, 37, 50)
VERDIGRIS = (120, 169, 163)
GLINT_COLORS = {VERDIGRIS, (201, 204, 187), (243, 230, 197)}


def require(condition, message):
    if not condition:
        raise ValueError(message)


def read_frames(path, width, height, count, palette, shadow=False):
    with Image.open(path) as image:
        require(image.format == "PNG" and image.mode == "RGBA", f"{path.name}: expected RGBA PNG")
        require(image.size == (width * count, height), f"{path.name}: unexpected size {image.size}")
        require(image.n_frames == 1, f"{path.name}: expected one static strip")
        frames = [image.crop((i * width, 0, (i + 1) * width, height)) for i in range(count)]
    for i, frame in enumerate(frames):
        label = f"{path.name}, frame {i}"
        alphas = frame.getchannel("A")
        require(alphas.getextrema() == (0, 255), f"{label}: needs transparent and opaque pixels")
        for r, g, b, a in set(frame.getdata()):
            rgb = (r, g, b)
            if a:
                require(rgb in palette, f"{label}: off-palette pixel {rgb}")
                require(a == 255 or (shadow and rgb == INK and 60 <= a <= 90),
                        f"{label}: invalid partial alpha {a} in {rgb}")
    return frames


def check_decal(name, frames):
    shapes = set()
    centers = set()
    for index, frame in enumerate(frames):
        label = f"decal_{name}, variant {index + 1}"
        alpha = frame.getchannel("A")
        left, top, right, bottom = alpha.getbbox()
        require(2 <= left < right <= 22 and 2 <= top < bottom <= 22,
                f"{label}: needs a two-pixel clear border")
        histogram = alpha.histogram()
        require(sum(histogram[1:]) <= int(24 * 24 * 0.30), f"{label}: more than 30% coverage")
        shape = alpha.crop((left, top, right, bottom))
        shapes.add((shape.size, shape.point(lambda a: 255 if a else 0).tobytes()))
        centers.add((left + right, top + bottom))
        if name == "rotting_log":
            require(sum(histogram[60:91]) > 0, f"{label}: expected a visible contact shadow")
    require(len(shapes) == len(frames), f"decal_{name}: repeated silhouette")
    require(len(centers) == len(frames), f"decal_{name}: repeated placement")


def check_rail(edge, frames):
    label = f"bridge_rail_{edge}"
    require(len({frame.tobytes() for frame in frames}) == 4, f"{label}: repeated variants")
    width = frames[0].width
    joins = ((0, 0, width, 1), (0, 23, width, 24)) if edge in "we" else (
        (0, 0, 1, width), (23, 0, 24, width),
    )
    for frame in frames:
        require(frame.getchannel("A").getbbox() == RAIL_BOXES[edge], f"{label}: wrong edge footprint")
    for first, second in product(frames, repeat=2):
        a = first.crop(joins[1])
        b = second.crop(joins[0])
        require(a.getchannel("A").tobytes() == b.getchannel("A").tobytes(),
                f"{label}: mismatched join")
        for join in joins:
            require(first.crop(join).tobytes() == second.crop(join).tobytes(),
                    f"{label}: wear modifies the end profile")


def check_glints(frames):
    counts = []
    widths = []
    for index, frame in enumerate(frames):
        active = [pixel[:3] for pixel in frame.getdata() if pixel[3]]
        require(set(active) <= GLINT_COLORS, f"water_glint: unexpected color in frame {index}")
        counts.append(len(active))
        left, _, right, _ = frame.getchannel("A").getbbox()
        widths.append(right - left)
    require(1 <= counts[0] <= 2 and 1 <= counts[-1] <= 2, "water_glint: invalid faint frames")
    require(counts[0] < counts[1] < counts[2] <= counts[3] <= 6, "water_glint: invalid buildup")
    require(counts[3] > counts[4] > counts[5], "water_glint: invalid fade")
    require(widths[0] < widths[1] < widths[2] <= widths[3], "water_glint: crest must widen")
    for index in (0, 5):
        active = {pixel[:3] for pixel in frames[index].getdata() if pixel[3]}
        require(active == {VERDIGRIS}, f"water_glint: frame {index} should be faint")


def main():
    hex_colors = re.findall(r"`#([0-9A-Fa-f]{6})`", (HD / "PALETTE.md").read_text(encoding="utf-8"))
    palette = {tuple(bytes.fromhex(color)) for color in hex_colors}
    require(len(palette) == 48, "expected the 48-color HD palette")
    for name in DECALS:
        path = HD / "tiles" / f"decal_{name}.png"
        check_decal(name, read_frames(path, 24, 24, 4, palette, shadow=name == "rotting_log"))
    for edge in RAIL_BOXES:
        path = HD / "tiles" / f"bridge_rail_{edge}.png"
        check_rail(edge, read_frames(path, 24, 24, 4, palette))
    check_glints(read_frames(HD / "sprites" / "water_glint.png", 12, 6, 6, palette))
    print("Verified 18 RGBA PNGs: 52 decals, 16 rails, and 6 glint frames.")


if __name__ == "__main__":
    main()
