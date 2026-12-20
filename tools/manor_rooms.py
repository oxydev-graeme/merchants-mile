"""Draw the three abandoned halls using the existing timber room kit."""
import math
import interior_art as a
from interior_art import box, diamond, ledge, greens, cabinet, ink, wood, cream, gold, oak

def table(x,y,w):
    for u in [x+3,x+w-6]:
        box(u,y,4,24,ink)
        box(u,y,2,21,oak)
    box(x,y,w,17,ink)
    for j in range(4):
        box(x+1,y+1+j*3,w-2,3,wood)
        box(x+1,y+1+j*3,w-2,1,oak)
    ledge(x,y+12,w)

def clock(x,y,r):
    for pad,col in [(0,ink),(2,gold),(3,wood),(5,cream)]:
        s=r-pad
        a.pen.ellipse((x-s,y+24-s,x+s,y+24+s),col)
    for i in range(12):
        box(x+round((r-7)*math.cos(i*math.pi/6)),y+round((r-7)*math.sin(i*math.pi/6)),1,2,wood)
    a.pen.line([(x-5,y+19),(x,y+24),(x+7,y+24)],ink,2)

def hall(i):
    a.kind='home'
    a.low,a.mid,a.light=a.themes[['traders','harbour','home'][i]]
    a.rng=a.Random(344+i)
    a.image=a.Image.new('RGBA',(240,200))
    a.pen=a.ImageDraw.Draw(a.image)
    a.shell()
    a.hearth()
    cabinet(17,-6,35,4)
    if i==0:
        # The nursery, with a silk canopy and a cradle.
        a.bed(23)
        for x in [20,54]:
            box(x,-3,3,68,wood)
            box(x,-3,1,68,gold)
        for x in range(19,58):
            box(x,-4,1,11+round(3*math.sin(x/3)),a.mid)
        cabinet(103,-6,34,3)
        for x in [90,135]:
            diamond(x,100,5,oak)
        box(90,99,46,3,wood)
        box(94,77,37,21,ink)
        box(96,78,33,14,cream)
        box(98,82,29,9,a.light)
        for x in range(95,133,5):
            box(x,80,2,16,oak)
        ledge(93,90,40)
        ledge(93,79,40)
    elif i==1:
        box(105,0,30,58,ink)
        box(110,9,20,44,wood)
        box(119,12,2,30,gold)
        diamond(120,43,6,gold)
        clock(120,6,18)
        table(80,87,79)
        for x in [89,115]:
            box(x,85,18,11,cream)
            for j in range(3):
                box(x+3,87+j*3,10-j,1,oak)
        clock(146,83,12)
    else:
        cabinet(101,-3,39,3)
        for x in [20,57,97,135,174]:
            table(x,80+int(9*math.sin(x)),32)
            for j in range(3):
                y=80+int(9*math.sin(x))
                box(x+3+j*9,y-2,7,9,'#b35539')
                greens(x+6+j*9,y-12,6)
        for x in range(28,220,22):
            greens(x,-15,a.rng.randint(9,27))
    for x in [15,183]:
        table(x,119,39)
        for j in range(5):
            u=x+4+j*6
            box(u,113+j%2,4,12,a.mid)
            box(u,110+j%2,2,4,gold)
            box(u+1,115,1,7,a.light)
    for x in [12,219]:
        for y in [36,72,132]:
            greens(x,y,9)
    for j in range(65):
        x,y=a.rng.choice([a.rng.randrange(16,68),a.rng.randrange(166,224)]),a.rng.randrange(50,155)
        box(x,y,3,1,a.rng.choice([wood,oak,'#ad9051']))
    a.image.save(a.OUT / f'manor_{i}.png')

for variant in range(3):
    hall(variant)
