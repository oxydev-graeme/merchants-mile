import argparse
from PIL import Image, ImageDraw

from catalogue import ART, HD, SIZES, WORK
from buildings import BUILDINGS
from props import PROPS

DRAWINGS = BUILDINGS | PROPS
NEAREST = Image.Resampling.NEAREST


def draw_sprites(destination):
    destination.mkdir(parents=True, exist_ok=True)
    for key, draw in DRAWINGS.items():
        draw().image.save(destination / f"{key}.png")


def preview(destination, keys, scale, output):
    """Inspect each sprite at integer zoom on a sampled town ground."""
    columns = 4
    cell = (max(SIZES[key][0] for key in keys)+8, max(SIZES[key][1] for key in keys)+5)
    rows = (len(keys)+columns-1)//columns
    sheet = Image.new("RGB", (cell[0]*scale*columns, (cell[1]*scale+19)*rows), "#20252c")
    draw = ImageDraw.Draw(sheet)
    grounds = ("street", "desert_sand", "town_floor", "grass")
    with Image.open(ART / "tiles" / "street.png") as tile:
        ground_size = tile.height
    for i, key in enumerate(keys):
        x = i % columns * cell[0] * scale
        y = i // columns * (cell[1] * scale + 19)
        draw.text((x+4,y+4), key, fill="#f3e6c5")
        ground = grounds[i % len(grounds)]
        with Image.open(ART / "tiles" / f"{ground}.png") as tile:
            tile = tile.crop((0,0,ground_size,ground_size)).resize((24,24),NEAREST).convert("RGBA")
        background = Image.new("RGBA", cell)
        for iy in range(0,cell[1],24):
            for ix in range(0,cell[0],24):
                background.paste(tile,(ix,iy))
        with Image.open(destination / f"{key}.png") as src:
            background.alpha_composite(src, ((cell[0]-src.width)//2,cell[1]-src.height-3))
        sheet.paste(background.resize((cell[0]*scale,cell[1]*scale),NEAREST),(x,y+19))
    sheet.save(output)


def contact_sheet(destination):
    sheet = Image.new("RGB", (1680, 1960), "#20252c")
    draw = ImageDraw.Draw(sheet)
    draw.text((24,20), "MERCHANT'S MILE    /    HD ART ROUND 3    /    TOWN", fill="#f3e6c5", font_size=27)
    draw.text((26,57),"Original at 4.5x  /  Redraw at 3x",fill="#b2bab0",font_size=16)
    x, y = 24, 88
    row_height = 0
    for key, (w,h) in SIZES.items():
        pane_width = max(w*3+24, 139)
        width = pane_width*2+10
        height = h*3+67
        if x+width > sheet.width-20:
            x, y = 24, y+row_height+14
            row_height = 0
        draw.rectangle((x,y,x+width-1,y+height-1),fill="#333945")
        draw.text((x+9,y+7),key.replace("_"," ").title(),fill="#f3e6c5",font_size=16)
        for j, (label, path) in enumerate((
            ("ORIGINAL",ART / "sprites" / f"{key}.png"),
            ("HD",destination / f"{key}.png"),
        )):
            px = x+5+j*pane_width
            draw.rectangle((px+2,y+29,px+pane_width-3,y+height-6),fill="#766952")
            draw.text((px+7,y+33),label,fill="#f3e6c5",font_size=11)
            if not path.exists():
                draw.text((px+7,y+54),"New sprite",fill="#f3e6c5",font_size=12)
                continue
            with Image.open(path) as src:
                src = src.resize((w*3,h*3),NEAREST)
                sheet.paste(src,(px+(pane_width-src.width)//2,y+height-src.height-8),src)
        x += width+12
        row_height = max(row_height,height)
    sheet.crop((0,0,sheet.width,y+row_height+24)).save(HD / "contact_sheet_run3.png")


def town_scene(destination):
    """Sample the town props together at the two gameplay pixel scales."""
    ground_names = ("desert_sand", "grass", "street", "town_floor", "water", "bridge")
    ground = {}
    for key in ground_names:
        with Image.open(ART / "tiles" / f"{key}.png") as strip:
            h = strip.height
            ground[key] = [
                strip.crop((x,0,x+h,h)).resize((24,24),NEAREST).convert("RGBA")
                for x in range(0,strip.width,h)
            ]
    scene = Image.new("RGBA", (432,240))
    for y in range(10):
        for x in range(18):
            key = "grass" if x >= 10 else "desert_sand"
            if 2 <= x <= 7 and 3 <= y <= 6:
                key = "town_floor"
            elif y in (4,5) or x in (4,5):
                key = "street"
            if x in (15,16):
                key = "bridge" if y in (4,5) else "water"
            variants = ground[key]
            variant = (x*17+y*23+x*y*11+y*y) % len(variants)
            scene.paste(variants[variant], (x*24,y*24))
    placements = [
        ("house_b",38,79), ("inn",103,75), ("tavern",188,71), ("house_c",266,80),
        ("house",323,75), ("market_stall",83,125), ("notice_board",121,122),
        ("planter",146,98), ("bench",157,119), ("well",172,148),
        ("lamp_post",220,123), ("player",191,128), ("toll_booth",345,113),
        ("smithy",52,212), ("barrel",88,213), ("workshop_hall",166,213),
        ("crates",203,211), ("trading_house",250,212), ("stable",317,211),
        ("haybale",347,224),
    ]
    for key, x, y in sorted(placements, key=lambda placement: placement[2]):
        path = ART / "sprites" / "player.png" if key == "player" else destination / f"{key}.png"
        with Image.open(path) as src:
            if key == "player":
                src = src.resize((18,24),NEAREST)
            scene.alpha_composite(src,(x-src.width//2,y-src.height))
    for scale in (2,3):
        scene.resize((scene.width*scale,scene.height*scale),NEAREST).convert("RGB").save(
            WORK / f"town_scene_{scale}x.png")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--draft", action="store_true")
    options = parser.parse_args()
    destination = WORK / "draft" if options.draft else HD / "sprites"
    draw_sprites(destination)
    suffix = "draft" if options.draft else "final"
    preview(destination, tuple(BUILDINGS), 4, WORK / f"buildings_{suffix}_4x.png")
    preview(destination, tuple(PROPS), 4, WORK / f"props_{suffix}_4x.png")
    preview(destination, tuple(SIZES), 1, WORK / f"town_{suffix}_1x.png")
    if not options.draft:
        contact_sheet(destination)
        town_scene(destination)
