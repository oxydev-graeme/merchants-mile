"""Build the comparison sheet and 4x UI/terrain review sheets."""
from itertools import cycle
from PIL import Image, ImageDraw, ImageFont

from draw import ART, HD, GOODS, WORK

BG = "#262532"
SLOT = "#333945"
RULE = "#53636e"
TITLE = "#f3e6c5"
MUTED = "#b2bab0"
NEAREST = Image.Resampling.NEAREST
TERRAINS = ("grass", "road", "sand", "town_floor")
FONT = ImageFont.load_default(size=13)
HEADING = ImageFont.load_default(size=22)
SMALL = ImageFont.load_default(size=11)


def load(path):
    with Image.open(path) as image:
        return image.convert("RGBA")


def scale(image, factor):
    return image.resize((image.width * factor, image.height * factor), NEAREST)


def center(canvas, image, x, y, width, height):
    canvas.alpha_composite(image, (x + (width-image.width)//2, y + (height-image.height)//2))


def tile(name, width, height, index):
    strip = load(HD / "tiles" / f"{name}.png")
    image = Image.new("RGBA", (width,height))
    for y in range(0, height, 24):
        for x in range(0, width, 24):
            variant = ((index+x//24+3*(y//24))%4)*24
            image.paste(strip.crop((variant,0,variant+24,24)),(x,y))
    return image


def slot(canvas, x, y, w, h):
    ImageDraw.Draw(canvas).rectangle((x,y,x+w-1,y+h-1),fill=SLOT,outline=RULE)


def comparison():
    fields = (("Old icon",62),("New icon",62),("Old Pack",106),("New Pack",106),
              ("Old pickup",72),("HD pickup",72))
    panel_width = 594
    row_height = 108
    sheet = Image.new("RGBA", (panel_width*2+36, 94+16*row_height+12), BG)
    draw = ImageDraw.Draw(sheet)
    draw.text((12,9), "Merchant's Mile / HD run 8", font=HEADING, fill=TITLE)
    draw.text((12,39), "Native pixels at 3x. Old pickups show the legacy icon reduced to its dropped size.",font=FONT,fill=MUTED)
    for i, good in enumerate(GOODS):
        col, row = divmod(i, 16)
        x0 = 12 + col * (panel_width+12)
        x = x0 + 89
        if row == 0:
            for label, w in fields:
                draw.text((x+w//2,75),label,font=SMALL,anchor="mt",fill=MUTED)
                x += w+2
        x = x0+89
        y = 94+row*row_height
        draw.text((x0+2,y+51),good,font=SMALL,anchor="lm",fill=TITLE)
        for k,(kind,w) in enumerate(fields):
            legacy = k % 2 == 0
            folder = "items" if "Pack" in kind else "icons"
            if k == 5:
                path = HD / "pickups" / f"{good}.png"
            elif legacy:
                path = WORK / "legacy" / folder / f"{good}.png"
            else:
                path = ART / folder / f"{good}.png"
            if k >= 4:
                ground = tile(TERRAINS[i % len(TERRAINS)],24,34,i)
                sheet.alpha_composite(scale(ground,3),(x,y))
            else:
                slot(sheet,x,y,w,102)
            if path.exists():
                art = load(path)
                if k == 4:
                    art = art.resize((12,12), NEAREST)
                center(sheet,scale(art,3),x,y,w,102)
            else:
                if k == 4:
                    slot(sheet,x+6,y+40,w-12,22)
                draw.text((x+w//2,y+51),"New good",font=SMALL,anchor="mm",fill=TITLE)
            x += w+2
    sheet.convert("RGB").save(HD / "contact_sheet_run8.png")


def review():
    fields = ("Trade icon","Pack item","Grass","Packed road","Sand","Cobbles")
    for start in range(0,len(GOODS),8):
        subset = GOODS[start:start+8]
        sheet = Image.new("RGBA", (654,50+136*len(subset)), BG)
        draw = ImageDraw.Draw(sheet)
        draw.text((10,6),"4x UI and terrain review",font=FONT,fill=TITLE)
        positions = (99,171,307,393,479,565)
        widths = (68,132,84,84,84,84)
        for x,w,field in zip(positions,widths,fields):
            draw.text((x+w//2,32),field,font=SMALL,anchor="mt",fill=MUTED)
        for i, good in enumerate(subset):
            y = 50+i*136
            draw.text((10,y+65),good,font=FONT,anchor="lm",fill=TITLE)
            for x,w,folder in zip(positions,widths,("icons","items")):
                slot(sheet,x,y,w,132)
                center(sheet,scale(load(ART / folder / f"{good}.png"),4),x,y,w,132)
            pickup = scale(load(HD / "pickups" / f"{good}.png"),4)
            for x,w,name in zip(positions[2:],widths[2:],TERRAINS):
                ground = scale(tile(name,21,24,start+i),4)
                center(sheet,ground,x,y,w,132)
                center(sheet,pickup,x,y-4,w,132)
        sheet.convert("RGB").save(WORK / f"review_{start//8+1}.png")


if __name__ == "__main__":
    comparison()
    review()
