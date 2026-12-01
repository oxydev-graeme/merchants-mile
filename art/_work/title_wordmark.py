"""Native-pixel lettering and two sign studies for the title panorama."""
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ART = Path(__file__).resolve().parents[1]
PAL = list(Image.open(ART / "hd/palette.png").convert("RGB").getdata())
SIZE = (392, 132)

# Individual serif outlines in the upper ribbon. Counters are cut from the face.
SMALL = {
    "M": (20, [(0,0),(6,0),(10,10),(15,0),(21,0),(19,2),(19,15),(21,17),
               (14,17),(16,15),(16,5),(10,16),(4,6),(4,15),(6,17),(0,17),(2,15),(2,2)], []),
    "E": (15, [(0,0),(15,0),(15,5),(12,2),(5,2),(5,7),(11,7),(13,5),
               (13,11),(11,9),(5,9),(5,15),(12,15),(16,12),(15,17),(0,17),(2,15),(2,2)], []),
    "R": (17, [(0,0),(12,0),(16,3),(16,7),(12,10),(16,15),(19,17),
               (12,17),(8,10),(5,10),(5,15),(7,17),(0,17),(2,15),(2,2)],
          [[(5,2),(11,2),(13,4),(13,6),(11,8),(5,8)]]),
    "C": (16, [(5,0),(13,0),(15,2),(16,0),(16,6),(12,3),(7,2),(4,4),(3,8),(4,13),
               (7,15),(12,15),(16,12),(16,15),(12,17),(5,17),(1,14),(0,10),(0,6),(2,2)], []),
    "H": (19, [(0,0),(7,0),(5,2),(5,7),(14,7),(14,2),(12,0),(19,0),(17,2),
               (17,15),(19,17),(12,17),(14,15),(14,9),(5,9),(5,15),(7,17),(0,17),(2,15),(2,2)], []),
    "A": (19, [(0,17),(2,15),(8,0),(11,0),(17,15),(19,17),(12,17),(14,15),
               (13,12),(6,12),(4,15),(6,17)], [[(7,10),(12,10),(9,4)]]),
    "N": (19, [(0,0),(6,0),(15,12),(15,2),(13,0),(19,0),(17,2),(17,17),(15,17),
               (4,4),(4,15),(6,17),(0,17),(2,15),(2,2)], []),
    "T": (17, [(0,0),(17,0),(17,5),(14,2),(10,2),(10,15),(13,17),(4,17),
               (7,15),(7,2),(3,2),(0,5)], []),
    "'": (5, [(1,0),(5,0),(5,3),(2,6),(0,6),(2,3),(1,2)], []),
    "S": (15, [(5,0),(12,0),(14,2),(15,0),(15,6),(11,2),(6,2),(3,4),(4,6),
               (12,8),(15,11),(15,14),(11,17),(4,17),(1,15),(0,17),(0,11),
               (4,14),(8,15),(12,13),(11,11),(3,9),(0,6),(1,3)], []),
}

# Engraved display face, from the lead-in swash on M to the flared foot of E.
MILE = [
    [(35,69),(33,65),(35,59),(42,54),(56,53),(75,54),(85,51),(95,51),(95,54),
     (91,57),(107,83),(120,56),(115,52),(116,50),(147,50),(146,53),(139,58),
     (139,98),(143,102),(151,104),(151,107),(117,107),(117,104),(124,100),
     (124,67),(104,106),(101,106),(78,69),(78,95),(82,101),(93,104),(93,107),
     (61,107),(61,104),(69,99),(71,94),(71,59),(57,58),(45,59),(40,63),(40,67),
     (45,69),(50,66),(52,68),(49,73),(42,74)],
    [(153,50),(185,50),(185,53),(178,55),(176,60),(176,98),(179,102),(186,104),
     (186,107),(152,107),(152,104),(160,101),(162,97),(162,59),(159,55),(153,53)],
    [(193,50),(228,50),(228,53),(221,55),(218,60),(218,101),(235,101),(247,98),
     (255,88),(259,88),(251,107),(192,107),(192,104),(200,101),(204,97),
     (204,60),(201,55),(193,53)],
    [(261,50),(314,50),(321,47),(324,47),(325,65),(321,65),(315,58),(307,55),
     (286,55),(286,73),(306,73),(312,69),(314,65),(318,65),(318,86),(314,86),
     (310,80),(306,79),(286,79),(286,101),(311,101),(325,98),(335,91),(339,83),
     (342,83),(343,89),(339,98),(331,105),(320,109),(304,107),(260,107),(260,104),
     (268,101),(272,97),(272,60),(269,56),(261,53)],
]


def stamp(mask, dx, dy):
    shifted = Image.new("L", SIZE)
    shifted.paste(mask, (dx, dy))
    return shifted


def gild(image, mask, top, bottom, face):
    """Cut the diagonally lit bevel out of the native silhouette."""
    outline = mask.filter(ImageFilter.MaxFilter(5))
    image.paste(PAL[0], mask=ImageChops.lighter(outline, stamp(outline, 2, 5)))
    for dy in range(5, 0, -1):
        image.paste(PAL[18 if dy > 2 else 38], mask=stamp(mask, 1, dy))
    ramp = Image.new("RGB", SIZE)
    pen = ImageDraw.Draw(ramp)
    for y in range(top, bottom + 1):
        t = (y - top) / max(1, bottom - top)
        color = face[0] if t < .10 else face[1] if t < .39 else face[2] if t < .67 else face[3]
        pen.line((0, y, SIZE[0], y), fill=PAL[color])
    image.paste(ramp, mask=mask)
    shadow = ImageChops.subtract(mask, stamp(mask, 1, -1))
    highlight = ImageChops.subtract(mask, stamp(mask, -1, 1))
    image.paste(PAL[38], mask=shadow)
    image.paste(PAL[7], mask=highlight)


def lettering(image, silver=False):
    large = Image.new("L", SIZE)
    draw = ImageDraw.Draw(large)
    for glyph in MILE:
        draw.polygon(glyph, fill=255)
    gild(image, large, 47, 109, (7, 27, 26, 22) if not silver else (7, 6, 30, 5))
    small = Image.new("L", SIZE)
    draw = ImageDraw.Draw(small)
    x = 99
    for letter in "MERCHANT'S":
        advance, outline, counters = SMALL[letter]
        draw.polygon([(x + a, 24 + b) for a, b in outline], fill=255)
        for counter in counters:
            draw.polygon([(x + a, 24 + b) for a, b in counter], fill=0)
        x += advance + 3
    gild(image, small, 24, 41, (7, 22, 27, 21))


def sparkle(draw, x, y, size):
    draw.line((x - size, y, x + size, y), PAL[22])
    draw.line((x, y - size, x, y + size), PAL[27])
    draw.point((x, y), PAL[7])


def ribbon():
    image = Image.new("RGBA", SIZE)
    draw = ImageDraw.Draw(image)
    for left in (True, False):
        points = [(85,26),(65,27),(42,33),(53,38),(47,48),(82,44),(92,38)]
        if not left:
            points = [(391 - x, y) for x, y in points]
        draw.polygon(points, fill=PAL[17], outline=PAL[0], width=2)
        draw.line(points[1:4], fill=PAL[38])
    draw.polygon([(73,29),(97,18),(135,16),(258,16),(295,19),(319,29),(312,44),
                  (277,49),(115,49),(79,45)], fill=PAL[23], outline=PAL[0], width=2)
    draw.line([(75,30),(98,20),(134,18),(259,18),(294,21),(316,30)], PAL[29], width=2)
    draw.line([(81,43),(118,47),(277,47),(310,42)], PAL[18], width=2)
    draw.polygon([(188,16),(196,8),(204,16),(196,23)], fill=PAL[38], outline=PAL[0])
    draw.line([(191,16),(196,11),(201,16)], PAL[22])
    lettering(image)
    # A narrow road etched into the cartouche, clear of the serifs.
    route = [(87,115),(123,119),(159,121),(180,120),(189,117),(203,115),
             (217,117),(223,121),(248,123),(275,121),(309,114)]
    draw.line(route, PAL[0], width=5)
    draw.line(route, PAL[38], width=3)
    draw.line([(x, y - 1) for x, y in route], PAL[22])
    for x, y in ((86,115),(310,114)):
        draw.polygon([(x-5,y),(x,y-4),(x+5,y),(x,y+4)], fill=PAL[18], outline=PAL[0])
        draw.point((x,y), PAL[27])
    for x, y, size in [(77,54,4),(177,63,3),(313,53,4),(331,100,2)]:
        sparkle(draw, x, y, size)
    return image


def guild_sign():
    image = Image.new("RGBA", SIZE)
    draw = ImageDraw.Draw(image)
    board = [(20,43),(51,31),(77,15),(137,7),(256,7),(315,15),(343,30),(371,42),
             (371,94),(342,108),(319,125),(73,125),(48,108),(20,96)]
    draw.polygon([(x+2,y+5) for x,y in board], fill=PAL[0])
    draw.polygon(board, fill=PAL[8], outline=PAL[38], width=3)
    draw.line(board[:8], PAL[22], width=2)
    for y in range(19, 123, 9):
        inset = 80 if y < 31 or y > 112 else 34
        draw.line((inset, y, 390 - inset, y), PAL[44])
    lettering(image, silver=True)
    for x in (41, 351):
        draw.ellipse((x-10, 74, x+10, 94), outline=PAL[21], width=2)
        for u, v in ((9,0),(0,9),(6,6),(6,-6)):
            draw.line((x-u,84-v,x+u,84+v), PAL[20], width=2)
        draw.ellipse((x-2,82,x+2,86), fill=PAL[27])
    return image


def build():
    brass, slate = ribbon(), guild_sign()
    brass.save(ART / "title/logo.png", optimize=True)
    sheet = Image.new("RGBA", (1584, 326), PAL[3])
    label = ImageDraw.Draw(sheet)
    for x, title, sign in ((6, "A / Brass ribbon and engraved road", brass),
                           (794, "B / Slate guild sign and cart wheels", slate)):
        sheet.alpha_composite(sign.resize((784, 264), Image.Resampling.NEAREST), (x, 42))
        label.text((x + 20, 19), title, font=ImageFont.load_default(size=18), fill=PAL[7])
    sheet.save(ART / "_work/title_wordmarks.png")


if __name__ == "__main__":
    build()
