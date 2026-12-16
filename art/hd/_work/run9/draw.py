"""HD sea art, drawn as discrete palette clusters with Pillow."""
from pathlib import Path
from PIL import Image, ImageDraw
import json

HD = Path(__file__).resolve().parents[2]
SPR = HD / "sprites"
TIL = HD / "tiles"
WORK = Path(__file__).resolve().parent
P = [tuple(bytes.fromhex(h)) for h in (
    "262532 463749 6A536A 404D59 677984 9BA8A6 C9CCBB F3E6C5 "
    "263F53 355B6C 487C81 78A9A3 2A413C 425C47 5C784F 80965B "
    "ADBA73 493636 6A493E 90644B B08256 D4A76E E6C991 854448 "
    "B1594B D0805C D49A48 F0CD75 766952 998967 BBAA83 996373 "
    "364E41 4F6A4B 6E8755 96A867 593F3A 7D5644 A07350 C29462 "
    "333945 53636E 819095 B2BAB0 2D4D5F 3E6B76 D29365 87795C"
).split()]

def C(i): return P[i] + (255,)
def canvas(w,h):
    im=Image.new("RGBA",(w,h)); return im,ImageDraw.Draw(im)
def rect(d,box,c): d.rectangle(box,fill=C(c))
def poly(d,pts,c): d.polygon(pts,fill=C(c))
def line(d,pts,c,w=1): d.line(pts,fill=C(c),width=w)
def save(im,name,where=SPR): im.save(where/name)

def roof(d,w,left,right,ridge,front,kind="slate"):
    dark,base,light=(0,3,42) if kind=="slate" else (23,25,46)
    poly(d,[(left,front),(ridge,5),(right-7,5),(right,front),(left,front)],dark)
    poly(d,[(left+2,front-3),(ridge,7),(right-8,7),(right-3,front-3)],base)
    line(d,[(ridge,7),(left+3,front-3)],light)
    for y in range(11,front-2,5):
        span=int((y-5)*(ridge-left)/max(1,front-5))
        x0=max(left+3,ridge-span+2)
        for x in range(x0,right-5,9):
            rect(d,(x+(y//5%2)*3,y,x+5+(y//5%2)*3,y+1),41 if kind=="slate" else 46)
    rect(d,(left,front-2,right,front),0 if kind=="slate" else 17)

def timber_front(d,x0,y0,x1,y1):
    rect(d,(x0,y0,x1,y1),18)
    rect(d,(x0+2,y0+2,x1-2,y1-2),30)
    for x in range(x0+4,x1,12): rect(d,(x,y0+1,x+2,y1-1),18)
    rect(d,(x0,y0+7,x1,y0+9),37)
    rect(d,(x0,y1-3,x1,y1-1),17)

def window(d,x,y,lit=False,bars=False):
    rect(d,(x-1,y-1,x+7,y+8),17)
    rect(d,(x,y,x+6,y+6),27 if lit else 10)
    rect(d,(x,y,x+4,y+2),7 if lit else 11)
    rect(d,(x-2,y+7,x+8,y+8),38)
    if bars:
        for bx in (x+2,x+5): rect(d,(bx,y,bx,y+6),3)

def barrel(d,x,y,broken=False):
    rect(d,(x+2,y,x+8,y+2),17)
    poly(d,[(x+1,y+2),(x+9,y+2),(x+10,y+10),(x+8,y+12),(x+2,y+12),(x,y+10)],18)
    rect(d,(x+2,y+3,x+8,y+8),20)
    rect(d,(x+1,y+5,x+9,y+6),3)
    rect(d,(x+1,y+9,x+9,y+10),3)
    if broken:
        rect(d,(x+3,y+2,x+7,y+5),0)
        line(d,[(x+7,y+4),(x+11,y+8)],22)

def harbour_master():
    im,d=canvas(48,48)
    timber_front(d,5,24,41,45)
    roof(d,48,2,44,15,26)
    rect(d,(20,9,25,19),17); rect(d,(21,10,24,17),29); rect(d,(19,8,26,9),3)
    rect(d,(14,31,23,46),17); rect(d,(16,33,21,45),20); rect(d,(20,38,21,39),27)
    window(d,28,32)
    rect(d,(1,29,10,43),0); rect(d,(2,30,9,41),3)
    for y,n in ((32,5),(35,4),(38,6)):
        rect(d,(3,y,3+n,y),6)
    # lantern beside door
    rect(d,(26,26,27,30),18); rect(d,(25,28,29,29),0); rect(d,(26,29,28,32),27)
    # short mast and striped signal flag
    rect(d,(40,3,41,31),18); rect(d,(39,3,42,4),6)
    poly(d,[(42,5),(47,7),(47,14),(42,12)],23)
    rect(d,(43,7,47,9),7)
    rect(d,(4,45,43,47),28)
    save(im,"harbour_master.png")

def warehouse():
    im,d=canvas(60,48)
    timber_front(d,4,22,54,44)
    roof(d,60,1,57,18,24,"clay")
    # broad double loading door and iron straps
    rect(d,(25,27,43,46),17); rect(d,(27,29,41,45),37)
    rect(d,(33,29,34,45),17)
    for y in (32,39): rect(d,(27,y,41,y+1),18)
    rect(d,(39,37,40,38),26)
    window(d,9,29,bars=True)
    # hoist beam, bracket and suspended hook
    rect(d,(33,20,47,22),17); line(d,[(43,20),(43,27),(41,29),(43,31),(45,29)],3)
    # stacked sacks, with stitched seams
    for x,y in ((4,40),(11,42),(17,39)):
        poly(d,[(x,y+6),(x+1,y+2),(x+4,y),(x+8,y+2),(x+9,y+6)],28)
        rect(d,(x+2,y+2,x+7,y+4),30); rect(d,(x+3,y+3,x+5,y+3),21)
    barrel(d,47,35)
    rect(d,(2,46,57,47),28)
    save(im,"warehouse.png")

def shipyard():
    im,d=canvas(72,54)
    # open timber roof and posts, unlike the closed stores
    poly(d,[(2,20),(17,7),(62,8),(70,21)],17)
    poly(d,[(5,18),(18,9),(61,10),(67,19)],3)
    for y in (12,16):
        for x in range(20,62,11): rect(d,(x,y,x+6,y+1),42)
    rect(d,(3,20,69,22),17)
    for x in (8,61): rect(d,(x,22,x+4,49),18)
    rect(d,(14,23,59,43),0)
    # slipway timbers converge under ribbed hull
    poly(d,[(13,51),(26,33),(50,33),(63,51)],28)
    for x in (17,25,33,41,49,57): line(d,[(x,50),(38+(x-38)//3,36)],19,2)
    poly(d,[(19,42),(28,34),(48,33),(57,42),(51,48),(24,48)],17)
    poly(d,[(22,41),(30,36),(47,35),(54,41),(48,45),(27,45)],20)
    for x in (27,34,41,48):
        line(d,[(x,44),(x-2,32),(x,27)],28,2)
        line(d,[(x,44),(x+2,32),(x,27)],38)
    # sawpit and timber pile
    rect(d,(2,46,14,48),18); rect(d,(3,43,12,44),21)
    for y in (39,42,45): rect(d,(1,y,12,y+1),20)
    line(d,[(54,45),(64,45),(66,51),(55,51)],0)
    rect(d,(57,47,63,48),37)
    rect(d,(2,51,69,53),28)
    save(im,"shipyard.png")

def customs_house():
    im,d=canvas(60,54)
    rect(d,(4,24,54,49),3)
    rect(d,(6,25,52,47),29)
    for y in (27,33,40,46):
        line(d,[(7,y),(52,y)],47)
        for x in range(9+(y%3)*5,52,12): rect(d,(x,y,x+1,y),28)
    roof(d,60,2,56,18,26)
    rect(d,(41,9,47,19),3); rect(d,(42,10,46,17),29); rect(d,(40,8,48,9),0)
    rect(d,(24,31,36,50),0); rect(d,(26,33,34,48),18)
    rect(d,(29,37,30,38),27)
    # small heraldic crest over entry
    poly(d,[(27,24),(33,24),(34,28),(30,31),(26,28)],23)
    rect(d,(29,25,31,28),27)
    window(d,10,31,bars=True); window(d,43,31,bars=True)
    # customs scales on a stone bench
    rect(d,(39,48,57,50),3); rect(d,(40,51,56,52),28)
    rect(d,(47,40,48,48),18); rect(d,(42,41,53,42),26)
    line(d,[(43,42),(43,45),(40,47),(46,47)],3)
    line(d,[(52,42),(52,45),(49,47),(55,47)],3)
    rect(d,(3,51,56,53),28)
    save(im,"customs_house.png")

def lighthouse():
    im,d=canvas(24,66)
    # flared stone base and tapered body
    poly(d,[(6,23),(17,23),(19,62),(21,65),(3,65),(5,62)],3)
    poly(d,[(7,23),(16,23),(17,62),(6,62)],6)
    rect(d,(8,24,11,62),7); rect(d,(13,24,15,62),43)
    for y in (32,43,55):
        rect(d,(6,y,17,y),5)
        rect(d,(8,y+1,9,y+1),43)
    rect(d,(6,39,17,44),23); rect(d,(7,40,15,42),24)
    rect(d,(10,54,13,64),3); rect(d,(11,55,12,63),41)
    # gallery and glass lantern
    rect(d,(3,20,20,22),0); rect(d,(4,21,19,22),42)
    for x in (4,7,16,19): rect(d,(x,16,x,20),3)
    rect(d,(6,8,17,19),0); rect(d,(8,10,15,18),10)
    rect(d,(10,10,12,18),43); rect(d,(7,13,16,14),3)
    poly(d,[(5,8),(9,4),(14,4),(19,8)],0)
    poly(d,[(8,7),(10,5),(14,5),(16,7)],23)
    rect(d,(11,1,12,4),3)
    save(im,"lighthouse.png")

def hull(d,w,h,level=0):
    # hull remains a side-on volume with an exposed deck and sharp right bow
    y=h-11-level
    left=3; right=w-3
    poly(d,[(left,y-4),(right-7,y-5),(right,y-8),(right-1,y+1),(right-8,h-2),(left+8,h-2),(left+2,h-5)],0)
    poly(d,[(left+2,y-3),(right-7,y-4),(right-2,y-7),(right-3,y),(right-9,h-4),(left+8,h-4),(left+4,h-6)],18)
    poly(d,[(left+6,y-6),(right-9,y-7),(right-6,y-5),(left+5,y-4)],38)
    line(d,[(left+7,h-6),(right-9,h-5)],37)
    for x in range(12,right-8,9):
        rect(d,(x,y+1,x+2,y+2),17)
    # dark waterline, no painted water
    line(d,[(left+9,h-2),(right-9,h-2)],8)
    line(d,[(left+12,h-1),(right-12,h-1)],8)
    return y

def mast(d,x,y,top):
    rect(d,(x-1,top,x,y),17)
    rect(d,(x,top,x,y-3),39)
    rect(d,(x-7,top+6,x+8,top+7),18)
    # bound sail and two tie points
    poly(d,[(x-6,top+5),(x+8,top+5),(x+7,top+8),(x-6,top+8)],30)
    for dx in (-4,1,6): rect(d,(x+dx,top+6,x+dx,top+7),18)
    line(d,[(x,top+1),(x-13,y-5)],28)
    line(d,[(x,top+1),(x+15,y-7)],28)

def ship_smack():
    im,d=canvas(36,30); y=hull(d,36,30)
    mast(d,17,y-5,4)
    rect(d,(20,13,29,14),18); rect(d,(19,15,28,16),30)
    rect(d,(9,21,13,22),3); save(im,"ship_smack.png")

def ship_coaster():
    im,d=canvas(48,39); y=hull(d,48,39,1)
    mast(d,24,y-6,3)
    rect(d,(9,y-9,17,y-6),17); rect(d,(10,y-8,16,y-7),20)
    rect(d,(32,y-9,39,y-6),17)
    rect(d,(31,y-12,39,y-11),18)
    save(im,"ship_coaster.png")

def ship_cog():
    im,d=canvas(60,51); y=hull(d,60,51,3)
    mast(d,30,y-7,3)
    poly(d,[(5,y-7),(18,y-8),(19,y-1),(6,y)],17)
    rect(d,(7,y-11,17,y-8),20)
    poly(d,[(43,y-9),(54,y-12),(55,y-1),(43,y-1)],17)
    rect(d,(44,y-13,54,y-10),20)
    for x in (9,15,47,52): rect(d,(x,y-7,x+1,y-5),0)
    rect(d,(23,y-2,39,y),3)
    save(im,"ship_cog.png")

def ship_carrack():
    im,d=canvas(78,63); y=hull(d,78,63,5)
    # tall stern castle left, raised forecastle right
    poly(d,[(4,y-14),(18,y-14),(23,y-2),(5,y-1)],17)
    rect(d,(7,y-19,19,y-14),20); rect(d,(6,y-20,20,y-19),0)
    poly(d,[(60,y-13),(73,y-17),(74,y-1),(60,y-1)],17)
    rect(d,(61,y-16,72,y-14),20)
    for x in (10,16,65,70): rect(d,(x,y-13,x+2,y-11),0)
    for x,top in ((22,12),(41,2),(58,13)):
        mast(d,x,y-7,top)
    # long, nested rigging arcs and gunports
    line(d,[(22,12),(41,3),(58,13),(73,y-17)],28)
    for x in (23,35,47,59):
        rect(d,(x,y+3,x+3,y+5),0)
        rect(d,(x+1,y+3,x+2,y+4),26)
    rect(d,(29,y-3,51,y-1),3)
    save(im,"ship_carrack.png")

def fishing_boat():
    im,d=canvas(27,18)
    poly(d,[(2,8),(21,7),(26,9),(22,16),(6,16)],0)
    poly(d,[(4,9),(21,9),(23,10),(20,14),(7,14)],19)
    poly(d,[(7,10),(20,10),(19,12),(8,12)],3)
    rect(d,(10,10,16,10),20)
    line(d,[(6,11),(1,4)],21,2); line(d,[(19,11),(24,3)],21,2)
    for x,y in ((10,11),(12,9),(14,11),(16,9)):
        rect(d,(x,y,x+1,y+1),15)
    line(d,[(8,15),(21,15)],8)
    line(d,[(10,17),(18,17)],8)
    save(im,"fishing_boat.png")

def pier_tiles(kind):
    im,d=canvas(96,24)
    for v in range(4):
        x=v*24
        rect(d,(x,0,x+23,23),17)
        rect(d,(x+1,1,x+22,22),18)
        if kind=="pier_ew":
            for bx in (0,6,12,18):
                rect(d,(x+bx,0,x+bx+4,23),19 if (bx//6+v)%2 else 37)
                line(d,[(x+bx+2,2),(x+bx+2,21)],38)
                rect(d,(x+bx+5,0,x+bx+5,23),0)
                for yy in (4,18): rect(d,(x+bx+3,yy,x+bx+3,yy),3)
        else:
            for by in (0,6,12,18):
                rect(d,(x,by,x+23,by+4),19 if (by//6+v)%2 else 37)
                line(d,[(x+2,by+2),(x+21,by+2)],38)
                rect(d,(x,by+5,x+23,by+5),0)
                for xx in (4,19): rect(d,(x+xx,by+3,x+xx,by+3),3)
        # side stringers continuous at tile boundaries
        if kind!="pier_ew":
            rect(d,(x,0,x+1,23),17); rect(d,(x+22,0,x+23,23),17)
        else:
            rect(d,(x,0,x+23,1),17); rect(d,(x,22,x+23,23),17)
        if kind=="pier" and v==2:
            rect(d,(x+14,11,x+19,13),0)
            rect(d,(x+15,9,x+18,14),3)
            rect(d,(x+15,10,x+18,11),42)
        if kind=="pier_end":
            # squared posts share the tile's underlying deck
            for px in (x+1,x+19):
                rect(d,(px,1,px+3,7),0); rect(d,(px+1,1,px+2,5),38)
                rect(d,(px,18,px+3,22),0); rect(d,(px+1,18,px+2,20),38)
            if v==1:
                d.ellipse((x+7,9,x+15,16),outline=C(21),width=2)
                d.ellipse((x+9,11,x+13,14),outline=C(18),width=1)
            if v==3:
                rect(d,(x+10,9,x+14,15),0); rect(d,(x+11,10,x+13,13),37)
    save(im,kind+".png",TIL)

def pirate_frame(direction=0,step=0):
    im,d=canvas(18,24)
    sway=(-1,0,1,0,1,0,-1,0)[step]
    # boots and dark hostile coat
    stride=(0,1,2,1,0,-1,-2,-1)[step]
    rect(d,(6+sway,19+max(0,stride),8+sway,23),0)
    rect(d,(11-sway,19+max(0,-stride),13-sway,23),0)
    if step in (1,3,5,7): rect(d,(6+(step%4),23,7+(step%4),23),17)
    poly(d,[(5,10),(13,10),(15,21),(10,20),(4,21)],0)
    rect(d,(6,12,12,18),1); rect(d,(6,17,13,18),17)
    rect(d,(9,17,10,18),27)
    # pale face, with head scarf tied out to one side
    rect(d,(6,4,12,10),20)
    rect(d,(5,3,13,6),23); rect(d,(6,4,12,5),24)
    rect(d,(13,4,14+(step%3),5),23)
    if direction==1:
        rect(d,(5,6,6,7),0); rect(d,(13,4,16,5),23)
    elif direction==2:
        rect(d,(11,6,12,7),0); rect(d,(2,4,5,5),23)
    elif direction==3:
        rect(d,(6,6,12,9),18)
    else:
        rect(d,(7,7,8,7),0); rect(d,(11,7,12,7),0)
    # raised blade, broad enough to survive game zoom
    rect(d,(3,12,5,17),20); rect(d,(2,13,3,18),3)
    line(d,[(3,14),(1+int(step>=4),9),(2+int(step>=4),5)],42,2)
    rect(d,(1,14,5,15),26)
    rect(d,(13,12+step%2,15,17),20)
    return im

def pirate():
    save(pirate_frame(),"pirate.png")
    im=Image.new("RGBA",(144,96))
    for row in range(4):
        for col in range(8): im.alpha_composite(pirate_frame(row,col),(col*18,row*24))
    save(im,"pirate_walk.png")

def wreck(searched=False):
    im,d=canvas(60,36)
    # the sand is deliberately transparent; the shoreline comes from terrain
    poly(d,[(2,25),(11,19),(28,24),(47,18),(57,24),(51,32),(15,33)],0)
    poly(d,[(5,24),(14,21),(29,26),(47,20),(54,24),(49,29),(15,30)],18)
    line(d,[(7,26),(20,30),(44,27),(53,22)],38,2)
    # exposed ribs curve upward, snapped mast angles away
    for x,top in ((11,14),(20,9),(30,12),(40,8),(49,16)):
        line(d,[(x,28),(x-2,top+3),(x+1,top)],17,2)
        rect(d,(x,top,x+2,top+1),39)
    line(d,[(30,23),(27,3)],18,3)
    line(d,[(27,3),(35,10)],21,2)
    # crate and stave barrel in foreground
    rect(d,(2,27,12,34),17)
    rect(d,(3,28,11,32),20)
    line(d,[(4,29),(10,32)],17)
    if searched:
        poly(d,[(3,28),(9,25),(14,27),(11,29)],20)
        rect(d,(5,29,9,31),0)
        barrel(d,50,22,True)
        line(d,[(12,33),(17,30)],20)
    else:
        barrel(d,48,22)
    rect(d,(17,35,42,35),28)
    save(im,"shipwreck_searched.png" if searched else "shipwreck.png")

def cove(searched=False):
    im,d=canvas(48,36)
    # surrounding rocks frame a cave-like dark center
    poly(d,[(1,27),(4,16),(11,10),(18,16),(29,12),(38,17),(46,27),(43,34),(3,34)],3)
    poly(d,[(4,25),(9,15),(13,13),(17,21),(27,16),(34,14),(42,25)],4)
    poly(d,[(9,28),(17,17),(30,17),(39,29)],0)
    poly(d,[(14,20),(25,11),(37,21),(33,27),(16,26)],12)
    line(d,[(14,20),(25,11),(37,21)],15,2)
    rect(d,(17,25,34,26),18)
    # flag and pirate emblem
    rect(d,(38,3,39,26),18)
    poly(d,[(39,5),(46,7),(46,14),(39,12)],0)
    rect(d,(42,8,43,9),6); rect(d,(41,11,45,11),6)
    # buried chest
    rect(d,(8,25,20,32),17)
    rect(d,(9,26,19,30),20)
    if searched:
        poly(d,[(8,25),(11,21),(20,23),(20,26)],18)
        rect(d,(10,27,18,29),0)
        line(d,[(30,31),(35,29)],19,2)
        barrel(d,32,23,True)
    else:
        rect(d,(13,25,15,31),26)
        barrel(d,29,22)
    rect(d,(16,35,31,35),28)
    save(im,"pirate_cove_searched.png" if searched else "pirate_cove.png")

def night_overlays():
    for name in ("harbour_master","warehouse","customs_house","lighthouse"):
        base=Image.open(SPR/(name+".png"))
        im,d=canvas(*base.size)
        if name=="lighthouse":
            rect(d,(8,10,15,18),26); rect(d,(9,11,14,16),27)
            rect(d,(11,11,12,16),7)
        elif name=="harbour_master":
            rect(d,(28,32,34,38),27); rect(d,(28,32,31,34),7)
            rect(d,(26,29,28,32),27)
        elif name=="warehouse":
            rect(d,(9,29,15,35),26); rect(d,(9,29,12,31),27)
        else:
            rect(d,(10,31,16,37),26); rect(d,(10,31,13,33),27)
            rect(d,(43,31,49,37),26); rect(d,(43,31,46,33),27)
        # Only areas already covered by the daylight silhouette remain.
        pix=im.load(); b=base.load()
        for y in range(im.height):
            for x in range(im.width):
                if b[x,y][3]==0: pix[x,y]=(0,0,0,0)
        save(im,name+"_night.png")

def metadata():
    path=HD/"anchors.json"; a=json.loads(path.read_text())
    # These are the only new buildings with a chimney.
    a["harbour_master"]={"chimneys":[[21,12]]}
    a["customs_house"]={"chimneys":[[43,12]]}
    path.write_text(json.dumps(a,indent=2)+"\n")
    path=HD/"swaps.json"; s=json.loads(path.read_text())
    # Slate roof on the harbour office shares the house-b ramp.
    for name in ("harbour_master","customs_house"):
        s[name]={"roof":s["house_b"]["roof"]}
    s["warehouse"]={"roof":s["house_c"]["roof"]}
    path.write_text(json.dumps(s,indent=2)+"\n")

def main():
    for fn in (harbour_master,warehouse,shipyard,customs_house,lighthouse,
               ship_smack,ship_coaster,ship_cog,ship_carrack,fishing_boat,pirate): fn()
    for name in ("pier","pier_ew","pier_end"): pier_tiles(name)
    for searched in (False,True): wreck(searched); cove(searched)
    night_overlays(); metadata()

if __name__=="__main__": main()
