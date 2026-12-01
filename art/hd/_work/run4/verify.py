from PIL import Image
from common import HD, PALETTE, SIZES, VARIANTS, WALKS, WORK
from review import contact_sheet, wall_block

ERRORS = []


def check(condition, context):
    if not condition:
        ERRORS.append(context)


def mask(im):
    return im.getchannel("A").point(lambda a: 255 if a == 255 else 0)


def check_cel(im, context, strict_anchor=False):
    w, h = im.size
    alpha = im.getchannel("A")
    opaque = mask(im)
    check(alpha.getextrema() == (0, 255), f"{context} needs artwork and clear background")
    check(opaque.crop((0, h-2, w, h)).getbbox(), f"{context} floats above its base")
    if strict_anchor:
        check(opaque.crop((w//2-2, h-1, w//2+2, h)).getbbox(),
              f"{context} misses the bottom-centre anchor")
    for y in range(h-5):
        check(all(a in (0, 255) for a in alpha.crop((0, y, w, y+1)).getdata()),
              f"{context} has semitransparency away from its contact shadow")


def check_walk(name, im, static):
    w, h = static.size
    count = WALKS[name]
    check(im.size == (w*count, h*4), f"{name} needs {count} columns and four rows")
    direction_first_cels = set()
    for y in range(4):
        frames = []
        for x in range(count):
            cel = im.crop((x*w, y*h, (x+1)*w, (y+1)*h))
            check_cel(cel, f"{name} row {y+1} frame {x+1}")
            frames.append(cel.tobytes())
        direction_first_cels.add(frames[0])
        check(len(set(frames)) == count, f"{name} row {y+1} has duplicate frames")
        with Image.open(WORK / f"{name}_{y}.gif") as preview:
            check(preview.n_frames == count, f"{name} row {y+1} preview has wrong frame count")
            check(preview.info.get("loop") == 0, f"{name} row {y+1} preview should loop")
            check(preview.size == (w*4, h*4), f"{name} row {y+1} preview is not at 4x")
    check(len(direction_first_cels) == 4, f"{name} needs four distinct directions")
    check(im.crop((0, 0, w, h)).tobytes() == static.tobytes(),
          f"{name} standing sprite differs from walk frame zero")


def verify():
    ink = PALETTE[0][:3]
    opaque_colors = set(PALETTE)
    check(len(opaque_colors) == 48, "Shared palette must contain 48 opaque colors")
    loaded = {}
    for name, size in SIZES.items():
        start = len(ERRORS)
        path = HD / "sprites" / (name+".png")
        try:
            with Image.open(path) as image:
                check(image.format == "PNG" and image.mode == "RGBA", f"{name} is not an RGBA PNG")
                im = image.convert("RGBA")
        except OSError as error:
            ERRORS.append(str(error))
            print(f"FAIL {name}")
            continue
        loaded[name] = im
        check(im.size == size and all(v % 3 == 0 for v in im.size),
              f"{name} is {im.size}, expected {size} (multiples of three)")
        for r, g, b, a in set(im.getdata()):
            check(a != 255 or (r, g, b, a) in opaque_colors, f"{name} has an unlisted opaque color")
            check(a in (0, 255) or ((r, g, b) == ink and 60 <= a <= 90),
                  f"{name} has an invalid shadow pixel")
        if name.endswith("_walk"):
            static = loaded.get(name[:-5])
            if static is not None:
                check_walk(name[:-5], im, static)
        elif name in VARIANTS:
            width = size[0]//VARIANTS[name]
            shapes = set()
            for i in range(VARIANTS[name]):
                cel = im.crop((i*width, 0, (i+1)*width, im.height))
                check_cel(cel, f"{name} variant {i+1}", strict_anchor=True)
                shapes.add(mask(cel).tobytes())
            check(len(shapes) == VARIANTS[name], f"{name} repeats a variant silhouette")
        else:
            check_cel(im, name)
        if name in ("palisade", "stone_wall"):
            alpha = wall_block(im).getchannel("A")
            body = alpha.crop((0, im.height-24, alpha.width, alpha.height))
            check(body.getextrema() == (255, 255), f"{name} has gaps in a 3x3 block")
            check(im.getchannel("A").getbbox() == (0, 0, *im.size), f"{name} doesn't span its tile")
        result = "PASS" if len(ERRORS) == start else "FAIL"
        print(f"{result} {name:25} {im.width:3} x {im.height:<3}")

    if len(loaded) == len(SIZES):
        expected = contact_sheet()
        with Image.open(HD / "contact_sheet_run4.png") as board:
            check(board.size == expected.size and board.convert("RGB").tobytes() == expected.tobytes(),
                  "Contact sheet is stale or clipped")
    if ERRORS:
        raise SystemExit("\n".join(ERRORS))
    print(f"Verified {len(loaded)} sprites, {sum(VARIANTS.values())} variants, "
          f"{sum(WALKS.values())*4} animation cels and two 3x3 wall blocks.")


if __name__ == "__main__":
    verify()

