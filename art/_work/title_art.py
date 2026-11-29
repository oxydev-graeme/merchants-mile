"""Draw the title's native-pixel, palette-limited scenery and wordmark."""
import math
import random
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter
from atelier import ROOT, PAL, blank

OUT = ROOT / 'title'
OUT.mkdir(exist_ok=True)
W, H = 640, 360
R = random.Random(1024)

def put(im, name):
    if name in ('sky', 'far', 'mid', 'lights', 'near'):
        for y in range(H):
            im.putpixel((W-1, y), im.getpixel((0, y)))
    im.save(OUT / (name + '.png'), optimize=True)

def box(d, xy, c):
    d.rectangle(xy, fill=PAL[c])

def line(d, xy, c, width=1):
    d.line(xy, fill=PAL[c], width=width)

def wave(x, base, a, b, phase=0):
    return round(base + a*math.sin(2*math.pi*x/W + phase) + b*math.sin(4*math.pi*x/W + phase*0.53))

# Every horizontal strip is a shared swatch: the dusk is banded like the game art.
sky = blank(W, H, 'N')
d = ImageDraw.Draw(sky)
for y, c in [(0,'N'),(43,'B'),(90,'E'),(125,'U'),(159,'v'),(189,'r'),(215,'O')]:
    box(d, (0,y,W-1,H-1), c)
for _ in range(98):
    x, y = R.randrange(5,W-5), R.randrange(5,125)
    c = 'I' if y < 70 else 'P'
    box(d, (x,y,x+(R.random()<.12),y), c)
for x,y in [(59,42),(125,79),(392,54),(557,93)]:
    box(d,(x-2,y,x+2,y),'P'); box(d,(x,y-2,x,y+2),'P')
    box(d,(x,y,x,y),'W')
# A small, square-edged half moon.
box(d,(510,44,523,57),'P'); box(d,(506,48,527,53),'P')
box(d,(514,40,519,61),'P'); box(d,(514,44,519,54),'W')
put(sky,'sky')

far = blank(W,H)
d = ImageDraw.Draw(far)
for x in range(W):
    y = wave(x,167,15,6,.7)
    box(d,(x,y,x,225),'V')
    y2 = wave(x,185,10,5,2.1)
    box(d,(x,y2,x,226),'A')
for x in range(6,W,7):
    y = wave(x,185,10,5,2.1)
    if R.random() < .72:
        line(d,[(x,y),(x,y-5-R.randrange(5))],'A')
        line(d,[(x-2,y-4),(x+2,y-4)],'A')
# Two birds are intentionally far enough from the seam to tile cleanly.
for x,y in [(164,104),(177,100),(183,106)]:
    line(d,[(x-3,y-1),(x,y),(x+3,y-1)],'K')
put(far,'far')

mid = blank(W,H)
d = ImageDraw.Draw(mid)
for x in range(W):
    ridge = wave(x,215,8,3,1.4)
    box(d,(x,ridge,x,H-1),'J')
    crest = wave(x,232,8,4,2.5)
    box(d,(x,crest,x,H-1),'G')
    road = wave(x,286,9,3,.9)
    box(d,(x,road-15,x,road+15),'d')
    box(d,(x,road-12,x,road+12),'s')
    box(d,(x,road-7,x,road+7),'h')
    if x % 19 < 5:
        box(d,(x,road-1,x+1,road),'P')
# A path from the town down into the horizontal caravan road.
d.polygon([(113,227),(139,227),(198,274),(212,284),(187,283)],fill=PAL['d'])
d.polygon([(120,229),(135,229),(202,277),(205,282),(192,281)],fill=PAL['s'])
for i in range(570):
    x,y = R.randrange(W),R.randrange(225,H)
    road = wave(x,286,9,3,.9)
    if abs(y-road)<19 or (x<210 and 225<y<282):
        continue
    c = R.choice(['J','J','M','M','L','d'])
    box(d,(x,y,x+R.randrange(1,4),y),c)
    if i%7==0:
        box(d,(x,y-2,x,y),c)
# Distant town: low silhouettes and little spires under the horizon.
for x,w,h in [(57,19,12),(77,26,16),(102,15,12),(120,30,18),(151,17,11),(170,22,13)]:
    base = 238
    box(d,(x,base-h,x+w,base),'D')
    d.polygon([(x-3,base-h),(x+w//2,base-h-8),(x+w+3,base-h)],fill=PAL['K'])
    for wx in range(x+4,x+w-3,7):
        box(d,(wx,base-h+5,wx+2,base-h+7),'g')
box(d,(136,205,141,235),'D'); d.polygon([(134,205),(138,195),(143,205)],fill=PAL['K'])
for x in [17,34,258,341,418,562,611]:
    y=wave(x,232,8,4,2.5)
    box(d,(x,y-9,x+1,y+1),'K')
    d.polygon([(x-3,y-8),(x+1,y-17),(x+5,y-8)],fill=PAL['J'])
put(mid,'mid')

# Flicker is a separate overlay, exactly aligned to the mid tile.
lights=blank(W,H)
d=ImageDraw.Draw(lights)
for x,y in [(82,226),(89,226),(108,230),(126,226),(134,226),(157,230),(175,228)]:
    box(d,(x,y,x+2,y+2),'y')
for x,y in [(54,244),(201,239)]:
    box(d,(x,y-5,x+1,y),'A'); box(d,(x-1,y-7,x+2,y-4),'g')
    box(d,(x,y-6,x+1,y-5),'y')
put(lights,'lights')

near=blank(W,H)
d=ImageDraw.Draw(near)
for x in range(W):
    edge=wave(x,343,3,2,1.9)
    box(d,(x,edge,x,H-1),'J')
    if x%17 in (0,1,2):
        line(d,[(x,edge),(x-1,edge-4)],'M')
for _ in range(135):
    x=R.randrange(W); y=R.randrange(342,360)
    box(d,(x,y,x+R.randrange(1,4),y),R.choice(['G','M','L','d']))
# Framing post on the right, milestone on the left.
box(d,(590,275,594,351),'D'); box(d,(591,275,592,351),'O')
box(d,(583,270,601,274),'K'); box(d,(587,259,597,269),'A')
box(d,(589,261,595,267),'g'); box(d,(590,262,594,265),'y')
box(d,(587,258,597,259),'S')
box(d,(40,325,58,344),'A'); box(d,(43,319,55,326),'T')
box(d,(44,320,54,322),'I'); box(d,(45,331,52,332),'I')
box(d,(48,327,50,337),'I')
put(near,'near')

# Two native-size frames combining the existing ox wagon and hired trader cels.
caravan=blank(128,32)
with Image.open(ROOT/'sprites/ox_wagon_walk.png') as wagon, Image.open(ROOT/'sprites/hired_trader_walk.png') as walker:
    for frame in range(2):
        # Rightward rows are row 2 of the existing four-direction sheets.
        cart=wagon.crop(((frame+1)*22,32,(frame+2)*22,48))
        person=walker.crop(((frame+1)*12,32,(frame+2)*12,48))
        caravan.alpha_composite(cart,(frame*64+20,7+(frame%2)))
        caravan.alpha_composite(person,(frame*64+3,9+(frame%2)))
        cd=ImageDraw.Draw(caravan)
        bx=frame*64
        line(cd,[(bx+16,21),(bx+23,18)],'O')
        box(cd,(bx+17,25,bx+42,26),'D')
put(caravan,'caravan')

# 5x7 hand-placed glyphs, spaced and outlined as pixels rather than a rasterized font.
GLYPHS={
'A':['01110','11011','11011','11111','11011','11011','11011'],
'C':['01111','11000','11000','11000','11000','11000','01111'],
'E':['11111','11000','11000','11110','11000','11000','11111'],
'H':['11011','11011','11011','11111','11011','11011','11011'],
'I':['11111','00100','00100','00100','00100','00100','11111'],
'L':['11000','11000','11000','11000','11000','11000','11111'],
'M':['11011','11111','11111','10101','10001','10001','10001'],
'N':['11001','11101','11101','10111','10111','10011','10011'],
'R':['11110','11011','11011','11110','11100','11010','11011'],
'S':['01111','11000','11000','01110','00011','00011','11110'],
'T':['11111','00100','00100','00100','00100','00100','00100'],
"'":['011','011','010','100','000','000','000'],
}
logo=blank(300,75)
mask=Image.new('L',logo.size,0)
md=ImageDraw.Draw(mask)
def lettering(text, y, cell):
    widths=[len(GLYPHS[ch][0]) for ch in text]
    total=(sum(widths)+len(widths)-1)*cell
    x=(300-total)//2
    for ch in text:
        rows=GLYPHS[ch]
        for gy,row in enumerate(rows):
            for gx,p in enumerate(row):
                if p=='1':
                    md.rectangle((x+gx*cell,y+gy*cell,x+(gx+1)*cell-1,y+(gy+1)*cell-1),fill=255)
        x+=(len(rows[0])+1)*cell
lettering("MERCHANT'S",9,3)
lettering('MILE',40,4)
outline=mask.filter(ImageFilter.MaxFilter(7))
logo.paste(PAL['K'],(0,0),outline)
logo.paste(PAL['D'],(0,0),mask)
pixels=logo.load(); mp=mask.load()
for y in range(logo.height):
    for x in range(logo.width):
        if mp[x,y]: pixels[x,y]=PAL['y' if y<38 else 'P']
ld=ImageDraw.Draw(logo)
# Gold rules carry a small road sign / mile marker motif.
box(ld,(72,65,131,66),'g'); box(ld,(170,65,229,66),'g')
box(ld,(145,59,155,71),'A'); box(ld,(147,57,153,60),'I')
box(ld,(149,63,151,68),'P'); box(ld,(142,71,158,72),'K')
put(logo,'logo')
print('Wrote',', '.join(p.name for p in OUT.glob('*.png')))
