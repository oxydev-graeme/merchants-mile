"""Small native-pixel drawing kit for the frontier art set."""
from pathlib import Path
from PIL import Image, ImageColor, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
PIGMENTS = [
    ('K','Ink','262532'), ('V','Damson','463749'), ('U','Heather','6a536a'),
    ('A','Gunmetal','404d59'), ('S','Blue iron','677984'), ('T','Pewter','9ba8a6'),
    ('I','Chalk','c9ccbb'), ('W','Linen','f3e6c5'), ('N','Offshore','263f53'),
    ('B','Sound','355b6c'), ('E','Estuary','487c81'), ('F','Verdigris','78a9a3'),
    ('J','Fir','2a413c'), ('G','Juniper','425c47'), ('M','Fern','5c784f'),
    ('L','Meadow','80965b'), ('H','Lichen','adba73'), ('D','Peat','493636'),
    ('R','Walnut','6a493e'), ('O','Bark','90644b'), ('C','Hide','b08256'),
    ('Y','Wheat','d4a76e'), ('P','Chaff','e6c991'), ('r','Oxide','854448'),
    ('t','Madder','b1594b'), ('u','Clay','d0805c'), ('g','Amber','d49a48'),
    ('y','Saffron','f0cd75'), ('d','Loam','766952'), ('s','Flint','998967'),
    ('h','Fawn','bbaa83'), ('v','Rosewood','996373')]
PAL = {k: ImageColor.getrgb('#'+c)+(255,) for k, _, c in PIGMENTS}

def blank(w,h,base=None):
    return Image.new('RGBA',(w,h),PAL[base] if base else (0,0,0,0))

def stamp(im, rows, x=0, y=0):
    """A period leaves the receiving surface showing."""
    rows = rows.split() if isinstance(rows,str) else rows
    for dy,row in enumerate(rows):
        for dx,k in enumerate(row):
            if k != '.' and 0 <= x+dx < im.width and 0 <= y+dy < im.height:
                im.putpixel((x+dx,y+dy), PAL[k])
    return im

def rect(im, box, k):
    ImageDraw.Draw(im).rectangle(box,fill=PAL[k])

def poly(im, pts, k):
    ImageDraw.Draw(im).polygon(pts,fill=PAL[k])

def line(im, pts, k):
    ImageDraw.Draw(im).line(pts,fill=PAL[k])

def dot(im,x,y,k):
    if 0<=x<im.width and 0<=y<im.height:
        im.putpixel((x,y),PAL[k])

def save(im,group,name):
    im.save(ROOT/group/(name+'.png'), optimize=True)
