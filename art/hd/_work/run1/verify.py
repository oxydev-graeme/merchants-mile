from collections import Counter

from PIL import Image

from tiles import HD, SIZE, GROUNDS, OBJECTS
from preview import PANEL, NEAREST, path_for


def check_strip(name, palette):
    path = HD / "tiles" / f"{name}.png"
    with Image.open(path) as image:
        assert image.format == "PNG", "file format"
        assert image.mode == "RGBA", f"format is {image.mode}"
        width, height = image.size
        assert width % 3 == height % 3 == 0, "dimensions must be divisible by three"
        assert height == SIZE and width == 4 * SIZE, f"unexpected size {image.size}"
        frames = [image.crop((x, 0, x + SIZE, SIZE)) for x in range(0, width, SIZE)]
    masks = []
    for i, frame in enumerate(frames):
        try:
            pixels = list(frame.getdata())
            counts = Counter(pixels)
            assert set(p for p in counts if p[3] == 255) <= palette, "opaque pixel outside palette"
            if name in OBJECTS:
                solid = frame.getchannel("A").point(lambda alpha: 255 if alpha == 255 else 0)
                assert 0 in solid.getdata() and 255 in solid.getdata(), "needs object and background"
                assert all(p[3] in (0, 255) or (60 <= p[3] <= 90 and p[:3] == (38, 37, 50))
                           for p in counts), "non-Ink or invalid-alpha shadow"
                assert all(p[3] in (0, 255) for p in pixels[:19 * SIZE]), "shadow has risen off ground"
                left, top, right, bottom = solid.getbbox()
                assert left > 0 and right < SIZE, "object cropped at a side"
                assert bottom == SIZE, "no bottom-row contact"
                assert any(solid.getpixel((x, 23)) for x in range(8, 17)), "contact too far off centre"
                masks.append(solid.tobytes())
            else:
                assert all(p[3] == 255 for p in counts), "ground must be opaque"
        except AssertionError as error:
            raise AssertionError(f"variant {i + 1}: {error}") from error
    assert len({f.tobytes() for f in frames}) == 4, "variants repeat"
    if masks:
        assert len(set(masks)) == 4, "variants must differ in silhouette"
    return frames


def check_contact_sheet():
    with Image.open(HD / "contact_sheet_run1.png") as image:
        for i, name in enumerate(GROUNDS + OBJECTS):
            x, y = 24 + i % 2 * 610, 108 + i // 2 * 126
            for j, legacy in enumerate((True, False)):
                source_cell = 16 if legacy else SIZE
                with Image.open(path_for(name, legacy)) as source:
                    assert source.size == (4 * source_cell, source_cell)
                    for variant in range(4):
                        left = variant * source_cell
                        cell = source.crop((left, 0, left + source_cell, source_cell)).convert("RGBA")
                        background = Image.new("RGBA", (72, 72), PANEL)
                        background.alpha_composite(cell.resize((72, 72), NEAREST))
                        px = x + 72 * variant + j * 300
                        actual = image.crop((px, y, px + 72, y + 72)).convert("RGB")
                        assert background.convert("RGB").tobytes() == actual.tobytes(), name


def main():
    with Image.open(HD / "palette.png") as swatch:
        assert swatch.size == (48, 1), swatch.size
        palette = set(swatch.convert("RGBA").getdata())
        assert len(palette) == 48
    frames = {}
    failures = []
    print(f"{'Strip':23} {'Size':7} {'Type':9} Check")
    for name in GROUNDS + OBJECTS:
        role = "object" if name in OBJECTS else "ground"
        try:
            frames[name] = check_strip(name, palette)
        except (AssertionError, OSError) as error:
            failures.append(f"{name}: {error}")
            print(f"{name:23} {'96x24':7} {role:9} FAIL")
        else:
            print(f"{name:23} {'96x24':7} {role:9} PASS")

    if failures:
        raise SystemExit("\n".join(failures))

    for ripe, picked in zip(frames["berry_bush"], frames["berry_bush_bare"]):
        assert ripe.getchannel("A").tobytes() == picked.getchannel("A").tobytes(), "bramble silhouette changed"
    check_contact_sheet()
    print("Passed 27 strips, 108 cels, matching bramble masks, and 216 exact-size contact-sheet placements.")


if __name__ == "__main__":
    main()
