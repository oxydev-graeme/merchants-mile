"""Original mill, sail and hedgerow sprites. Two texels per world unit."""
from pathlib import Path
from random import Random
from PIL import Image, ImageDraw

out = Path("art/hd/woodland")
rng = Random(815)
ink, deep, timber, sun = "#2d2030", "#502e30", "#945237", "#d89352"
def start(w,h):
    global art, pen
    art=Image.new("RGBA",(w,h))
    pen=ImageDraw.Draw(art)
def box(x,y,w,h,c):
    pen.rectangle((x,y,x+w-1,y+h-1),c)
def dot(x,y,r,c):
    pen.ellipse((x-r,y-r,x+r,y+r),c)
def bar(x,y,w):
    box(x,y,w,5,ink)
    box(x+1,y,w-2,3,timber)
    box(x+1,y,w-2,1,sun)
def hedge(x,y):
    for j in range(19):
        a,b=x+rng.randrange(-6,7),y+rng.randrange(-3,4)
        dot(a,b,3,"#253337")
        dot(a,b-1,2,rng.choice(["#36563a","#496235","#567435"]))
        box(a-1,b-3,2,1,rng.choice(["#889c44","#678639","#a8b45b"]))
    for j in range(4):
        a,b=x+rng.randrange(-6,6),y+rng.randrange(-4,4)
        box(a,b,2,2,"#bb4639")
        box(a,b,1,1,"#ff9953")
start(48,26)
pen.ellipse((2,16,45,24),"#29192670")
for x,y in [(10,15),(19,9),(29,11),(38,15),(24,16)]:
    hedge(x,y)
art.save(out/"hawthorn.png")

start(80,128)
pen.ellipse((6,113,76,126),"#24142678")
# Limewashed masonry, with a stone plinth and a shaded east face.
for y in range(43,120):
    left=24-(y-43)//7
    right=80-left
    box(left-2,y,right-left+5,1,ink)
    for x in range(left,right+1):
        f=(x-left)/(right-left)
        k=0 if f<.09 else 1 if f<.35 else 2 if f<.65 else 3 if f<.84 else 4
        colors=["#c49163","#ffe0a1","#eec388","#ba8058","#875044"] if y<109 else ["#846457","#b39778","#957966","#765951","#533c43"]
        box(x,y,1,1,colors[k])
        if y%5==0 and y>=109 or (x+5*(y//5%2))%11==0 and y>=109:
            box(x,y,1,1,deep)
    if y%4==0:
        box(rng.randrange(left+1,right-6),y,4,1,"#66333744")
for y in [55,80]:
    bar(19 if y==55 else 16,y,43 if y==55 else 49)
for x in [31,45]:
    box(x,63,7,12,deep)
    box(x+1,64,5,9,"#334554")
    box(x+1,64,2,4,"#88a4a4")
    box(x+1,68,5,1,timber)
    box(x+3,64,1,10,timber)
    bar(x-1,74,9)
# Timber gallery, railing and diagonal braces.
for x in (10,55):
    pen.line((x,88,x+13,99) if x==10 else (x+13,88,x,99),deep,4)
for x in range(5,77,7):
    box(x,73,3,15,deep)
    box(x,74,1,12,sun)
bar(3,72,75)
bar(2,85,77)
# Arched oak door.
for rad,c in [(11,deep),(9,sun),(8,ink),(6,timber)]:
    dot(40,103,rad,c)
    box(40-rad,103,rad*2+1,17,c)
for x in (35,39,43):
    box(x,100,1,19,deep)
for y in [105,115]:
    box(34,y,6,2,ink)
dot(44,110,1,"#f4bc53")
bar(27,119,27)
# Curved shingled cap with staggered slate courses.
for y in range(17,51):
    w=int(26*((y-16)/34)**.64)
    box(39-w,y,2*w+3,1,ink)
    for x in range(40-w,41+w):
        k=(y-17)%5
        shade=["#452935","#bc6540","#9a4537","#863734","#672e32"][k]
        if (x+4*(y//5%2))%9==0:
            shade="#602935"
        if x>40+w*.36:
            shade=["#392336","#884137","#713237","#682b34","#592836"][k]
        box(x,y,1,1,shade)
bar(12,50,57)
box(39,4,2,16,deep)
pen.polygon([(41,5),(55,8),(41,11)],"#cc5036")
dot(40,16,3,ink)
dot(39,15,2,sun)
dot(40,46,9,ink)
dot(40,46,7,timber)
hedge(15,116)
hedge(64,114)
art.save(out/"post_mill.png")

start(18,46)
# A single ribbed flax sail, attached to its spar at the right edge.
box(12,0,5,46,ink)
box(13,1,3,44,timber)
box(13,1,1,44,sun)
box(1,2,12,31,deep)
for y in range(3,32):
    box(2,y,11,1,["#ffedba","#f5d493","#f5d493","#ebc489","#d6a873","#af7751"][y%6])
    box(2,y,1,1,"#c6925c")
    box(10,y,1,1,"#ffdf9c")
for y in range(2,34,6):
    box(0,y,17,1,deep)
    box(13,y,3,1,"#f4cd80")
pen.line((1,33,13,40),deep)
art.save(out/"flax_sail.png")
