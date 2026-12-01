from common import ART, HD, SIZES, VARIANTS, WALKS, WORK
from PIL import Image, ImageDraw, ImageFont


def load(root, name):
    with Image.open(root / "sprites" / (name + ".png")) as im:
        return im.convert("RGBA")


def scale(im, factor):
    return im.resize((round(im.width*factor), round(im.height*factor)),
                     Image.Resampling.NEAREST)


def font(name, size):
    try:
        return ImageFont.truetype(name, size)
    except OSError:
        return ImageFont.load_default(size=size)


TITLE = font("georgia.ttf", 34)
LABEL = font("consola.ttf", 17)
BODY = font("consola.ttf", 14)
GROUND = {"tree_large": "forest_floor", "pine": "forest_floor",
          "boulder": "hills", "crag": "mountain", "palisade": "grass",
          "stone_wall": "grass", "camel": "desert_sand", "shrine": "street"}


def terrain(tile, size):
    source = next(p for p in (HD / "tiles" / (tile+".png"),
                             ART / "tiles" / (tile+".png")) if p.is_file())
    with Image.open(source) as im:
        tile_size = im.height
        count = im.width // tile_size
        patch = im.convert("RGBA")
    w, h = size
    bg = Image.new("RGBA", size)
    for y in range(0, h, tile_size):
        for x in range(0, w, tile_size):
            ix = (x//tile_size*7+y//tile_size*3) % count * tile_size
            bg.paste(patch.crop((ix, 0, ix+tile_size, tile_size)), (x, y))
    return bg


def montage(name, size=3, background=None):
    im = load(HD, name)
    if background:
        plate = terrain(background, im.size)
        plate.alpha_composite(im)
        im = plate
    return scale(im, size)


def wall_block(im, count=3):
    plate = Image.new("RGBA", (count*24, im.height+(count-1)*24))
    for y in range(count):
        for x in range(count):
            plate.alpha_composite(im, (x*24, y*24))
    return plate


def contact_sheet():
    board = Image.new("RGB", (1240, 3600), "#242b31")
    d = ImageDraw.Draw(board)
    d.text((30, 21), "Merchant's Mile / HD run 4", font=TITLE, fill="#f3e6c5")
    d.text((32, 69), "Wilds, camp and transport   |   HD 3x / original 4.5x", font=BODY, fill="#aeb9b1")
    x, y, row = 30, 110, 0
    for name in SIZES:
        if name.endswith("_walk"):
            continue
        hd, old = montage(name), scale(load(ART, name), 4.5)
        width, height = hd.width+old.width+38, max(hd.height, old.height)+62
        assert width <= board.width-55
        if x+width > board.width-25:
            x, y, row = 30, y+row+12, 0
        d.rectangle((x, y, x+width-1, y+height), fill="#303939")
        d.text((x+9, y+7), name, font=LABEL, fill="#f3e6c5")
        for label, im, at in (("HD", hd, x+9), ("ORIGINAL", old, x+23+hd.width)):
            d.text((at, y+31), label, font=BODY, fill="#aab3a4")
            board.paste(im, (at, y+52), im)
        x += width+10
        row = max(row, height)
    y += row+22
    for name in WALKS:
        name += "_walk"
        hd, old = montage(name), scale(load(ART, name), 4.5)
        height = max(hd.height, old.height)+57
        assert 64+hd.width+old.width <= 1209
        d.rectangle((30, y, 1209, y+height), fill="#303939")
        d.text((40, y+7), name, font=LABEL, fill="#f3e6c5")
        for label, im, at in (("HD", hd, 40), ("ORIGINAL", old, 64+hd.width)):
            d.text((at, y+31), label, font=BODY, fill="#aab3a4")
            board.paste(im, (at, y+51), im)
        y += height+12
    assert y+18 <= board.height
    return board.crop((0, 0, board.width, y+18))


def review():
    for label, names in (
        ("wild", list(VARIANTS)),
        ("places", list(SIZES)[4:10]),
        ("camp", list(SIZES)[10:21]),
    ):
        board = Image.new("RGB", (1180, 840), "#2c3635")
        d = ImageDraw.Draw(board)
        x, y, row = 12, 10, 0
        for name in names:
            tile = GROUND.get(name, "forest_floor" if label == "places" else "grass")
            im = montage(name, 4, tile)
            if name in ("palisade", "stone_wall"):
                sprite = wall_block(load(HD, name))
                bg = terrain(tile, sprite.size)
                bg.alpha_composite(sprite)
                im = scale(bg, 4)
            span = max(im.width+20, 157)
            if x+span > board.width:
                x, y, row = 12, y+row+10, 0
            d.text((x, y), name, fill="white", font=BODY)
            board.paste(im, (x, y+21))
            x += span
            row = max(row, im.height+21)
        board.crop((0, 0, board.width, y+row+12)).save(WORK / f"review_{label}.png")
    for name in WALKS:
        tile = GROUND.get(name, "road")
        im = montage(name+"_walk", 4, tile)
        im.save(WORK / f"review_{name}.png")

    # Show the proportions and contrast at native resolution, with room
    # between objects and both kinds of terrain behind each one.
    names = [name for name in SIZES if not name.endswith("_walk")]
    row_count = (len(names)+2)//3
    board = Image.new("RGB", (620, 8+row_count*92), "#2c3635")
    d = ImageDraw.Draw(board)
    for i, name in enumerate(names):
        x, y = 12+(i%3)*204, 8+(i//3)*92
        im = montage(name, 1, GROUND.get(name, "grass"))
        d.text((x, y), name, fill="white", font=BODY)
        board.paste(im, (x, y+17))
    board.save(WORK / "review_native.png")


if __name__ == "__main__":
    review()
    contact_sheet().save(HD / "contact_sheet_run4.png")

