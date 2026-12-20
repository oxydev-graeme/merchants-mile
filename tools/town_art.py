"""Original town props, in 2x world units. Run from the project root."""
from math import cos, sin, pi, tau
from pathlib import Path
from random import Random
from PIL import Image, ImageDraw

out = Path("art/hd/woodland")
rng = Random(889)
ink, dark, wood, oak, gold, pale = "#352532","#593235","#89503b","#b77948","#e3ac61","#ffe4a3"
steel = ["#36303e","#555165","#838993","#c8c5b3"]
shadow = "#291e3059"

def canvas(w,h):
    global im, d
    im = Image.new("RGBA",(w,h))
    d = ImageDraw.Draw(im)

def box(x,y,w,h,c):
    d.rectangle((x,y,x+w-1,y+h-1),c)

def disc(x,y,r,c):
    d.ellipse((x-r,y-r,x+r,y+r),c)

def plank(x,y,w):
    box(x,y,w,5,ink)
    box(x+1,y+1,w-2,3,wood)
    box(x+1,y+1,w-2,1,oak)
    for i in range(x+2,x+w-3,4):
        box(i,y+1,2,1,rng.choice([gold,oak]))
        box(i+1,y+3,2,1,dark)
    for i in (x+2,x+w-3):
        box(i,y+2,1,1,ink)

def save(name):
    im.save(out/(name+".png"))

# Eight-point mariner's rose. Individual voussoirs with weathered joints.
canvas(88,88)
cx=cy=44
def polar(r,a):
    return (round(cx+r*cos(a)),round(cy+r*sin(a)))

for radius,col in [(43,"#463a3c"),(42,"#c2a579"),(41,"#54464a"),(35,"#d1b78b"),(34,"#52454a"),(33,"#786960")]:
    disc(cx,cy,radius,col)
for i in range(40):
    a=i*tau/40
    b=a+tau/40-.026
    d.polygon([polar(36,a),polar(40,a),polar(40,b),polar(36,b)],rng.choice(["#afa083","#aa9573","#928168"]) if i%5 else "#92503a")
    d.line((polar(40,a),polar(40,b)),"#ddc392" if i>20 else "#79685c")
for i in range(600):
    p=polar(rng.uniform(1,33),rng.random()*tau)
    d.point(p,rng.choice(["#8e7c6f","#675b57"]))
for i in range(24):
    disc(*polar(29,i*tau/24),1,"#b8a17a")
for i in [1,3,5,7,0,2,4,6]:
    a=i*pi/4
    tip=polar(25 if i%2 else 33,a)
    for side,color in [(1,"#6b4140"),(-1,"#dfba7d")]:
        d.polygon([(44,44),polar(10,a+side*.76),tip],color,"#453943")
        d.line((polar(10,a+side*.76),tip),"#a88057" if side==1 else "#f3d699")
for r,c in [(8,ink),(7,gold),(6,dark),(4,oak),(2,pale)]:
    disc(44,44,r,c)
save("compass_rose")

canvas(104,20)
for j,col in enumerate(["#ffbd39","#ff7760","#c793e6","#f7eabe"]):
    x=j*26
    box(x+2,17,23,3,shadow)
    plank(x+2,13,22)
    for i in range(28):
        a,b=x+rng.randrange(4,22),rng.randrange(6,12)
        disc(a,b,2,"#253730")
        disc(a,b-1,1,rng.choice(["#52753f","#90a545"]))
    for a,b in [(4,8),(9,4),(14,7),(20,5),(17,10)]:
        disc(x+a,b+1,2,dark)
        disc(x+a,b,2,col)
        box(x+a-1,b-1,2,1,"#ffffd6")
        box(x+a,b,1,1,wood)
    plank(x+1,11,24)
    for a in [4,20]:
        box(x+a,12,2,6,steel[0])
        box(x+a,12,1,5,steel[2])
save("flower_boxes")

canvas(88,20)
for j,col in enumerate(["#dc5140","#f2b847","#9aabbc","#eddab0"]):
    x=22*j
    box(x,17,22,3,shadow)
    box(x+2,6,18,12,dark)
    for i in range(7):
        a,b=x+4+4*(i%4)+2*(i//4),4+3*(i//4)+i%2
        disc(a,b,3,ink)
        disc(a,b,2,col)
        box(a-1,b-1,2,1,pale)
        box(a,b-3,1,2,wood)
    for y in [8,13]:
        plank(x+1,y,20)
    for a in [3,17]:
        box(x+a,9,2,8,oak)
        box(x+a,10,1,1,dark)
        box(x+a,15,1,1,dark)
save("goods_crates")

canvas(20,38)
box(7,9,6,29,ink)
box(8,12,4,26,wood)
box(8,12,1,25,oak)
for y in [22,32]:
    box(6,y,8,3,ink)
    box(7,y,5,1,steel[2])
for r,c in [(3,ink),(2,gold)]:
    disc(10,3,r,c)
for y in range(6):
    box(6-y,5+y,8+2*y,1,[dark,oak,wood,dark,ink,gold][y])
box(2,11,16,12,ink)
for x in [4,9,14]:
    box(x,12,3,9,"#c5552d")
    box(x,13,3,6,"#ffae3d")
    box(x,14,2,4,"#fff8b7")
box(3,22,14,1,oak)
save("harbour_lamp")

canvas(48,38)
box(1,33,46,4,shadow)
for x in (4,34):
    box(x,17,6,18,ink)
    box(x+1,18,4,16,wood)
    box(x+1,19,1,14,oak)
plank(5,26,32)
plank(1,14,42)
plank(0,18,44)
for x in range(3,41,5):
    box(x,15,4,1,gold)
save("joinery")
for y,w in enumerate([32,32,30,28,24,14,12,10,10,14,18,20]):
    x=21-w//2
    box(x,3+y,w,1,steel[0])
    box(x+2,3+y,w-4,1,steel[1])
    box(x+2,3+y,w//3,1,steel[2])
box(5,4,31,1,steel[3])
box(10,2,18,2,ink)
box(11,2,16,1,steel[2])
save("anvil_stand")

canvas(48,38)
for i in range(3):
    x=6+i*12
    box(x-5,6,13,19,ink)
    box(x-4,7,11,17,oak)
    box(x-4,8,3,14,gold)
    box(x,7,2,17,dark)
    box(x+1,8,1,16,wood)
    box(x-3,8,1,5,pale)
    box(x-2,3,6,4,ink)
    box(x-1,4,4,2,gold)
for y in [17,22]:
    plank(0,y,42)
box(1,27,47,3,dark)
box(3,27,44,1,oak)
for x in [8,32]:
    for r,c in [(8,ink),(7,wood),(6,oak),(5,ink)]:
        disc(x,29,r,c)
    for i in range(4):
        a=i*pi/4
        d.line((x-5*cos(a),29-5*sin(a),x+5*cos(a),29+5*sin(a)),wood)
    disc(x,29,2,gold)
    disc(x,29,1,dark)
save("sack_cart")

# Grayscale silk is dyed in game. Separate gold embroidery follows the identical deformation.
canvas(32,28)
for x in range(16):
    h=27-min(x,15-x)
    v=[48,98,170,225,255,212,174,156,152,164,186,234,250,190,93,44][x]
    box(x,0,1,h,(v,v,v,255))
    box(x,h-2,1,1,ink)
    box(x+16,h-3,1,1,gold)
for x in [2,7,12]:
    box(x+16,0,2,3,oak)
    box(x+16,0,1,2,pale)
for y in [4,18]:
    box(18,y,12,1,gold)
for x in [19,28]:
    box(x,6,1,1,pale)
    box(x,16,1,1,pale)
for j in range(-5,6):
    w=max(1,4-abs(j)*2)
    box(24-w,11+j,2*w,1,pale if j<1 else gold)
box(23,10,2,3,dark)
save("silk_banner")

# Three texels per world unit in the estate garden and fishing view.
canvas(48,48)
for y in range(0,48,12):
    for x in range(-8 if y%24 else 0,48,16):
        d.rounded_rectangle((x,y,x+15,y+11),3,rng.choice(["#d3a361","#bf8e60","#cca471"]),"#997150")
        box(x+3,y+1,10,1,"#ecc685")
        for i in range(6):
            box(x+rng.randrange(2,14),y+rng.randrange(3,10),2,1,rng.choice(["#daae76","#b48963"]))
save("garden_path")
canvas(48,48)
for y in (12,28):
    plank(0,y,48)
    plank(0,y+4,48)
for x in (6,33):
    box(x,5,9,40,ink)
    box(x+1,6,7,37,wood)
    box(x+1,6,2,36,oak)
    box(x+5,8,1,32,dark)
    plank(x-1,3,11)
    for y in (15,31):
        disc(x+4,y,2,steel[0])
        box(x+3,y-1,2,2,steel[2])
save("garden_fence")
canvas(54,54)
for r,c in [(26,"#444238"),(24,"#957a50"),(21,"#174354"),(18,"#296274"),(15,"#357d81")]:
    disc(27,27,r,c)
for i in range(17):
    x,y=map(round,(27+23*cos(i*tau/17),27+23*sin(i*tau/17)))
    disc(x,y,4,"#514e4b")
    disc(x,y-1,3,"#868373")
    box(x-2,y-3,4,1,"#ceb88f")
for x,y in [(13,22),(17,16),(34,40),(39,34)]:
    disc(x,y,4,"#244735")
    disc(x,y-1,3,"#75a348")
    box(x,y-3,2,1,"#bbd466")
save("garden_pool")

def crown(cx,cy,w,h,num,r):
    for i in range(num):
        a,b=rng.random()*tau,rng.random()**.5
        x,y=round(cx+cos(a)*b*w),round(cy+sin(a)*b*h)
        disc(x,y,r,"#253c36")
        disc(x,y-1,r-1,rng.choice(["#395633","#476d3b","#56803e"]))
        for j in range(r):
            u,v=x+rng.randint(-r+1,r-1),y-rng.randint(1,r)
            box(u,v,2,2,rng.choice(["#728f42","#87a44a","#aec057"]))
canvas(78,96)
d.ellipse((13,80,66,95),shadow)
for x in [14,39,64]:
    d.line((x,42,39,72,39,85),ink,11)
    d.line((x,42,39,72,39,85),wood,8)
    d.line((x-2,42,37,72,37,85),oak,2)
crown(39,33,29,24,110,8)
save("orchard")
for x,y in [(21,23),(32,44),(45,14),(52,34),(61,49),(12,39),(36,28)]:
    disc(x,y,4,dark)
    disc(x,y-1,3,"#d64431")
    box(x-2,y-3,2,2,"#ffac64")
    box(x,y-6,1,3,dark)
save("orchard_ripe")
canvas(48,48)
crown(24,26,18,13,52,5)
save("herb_bed")
for i in range(17):
    x,y=rng.randrange(6,42),rng.randrange(12,37)
    disc(x,y,2,rng.choice([pale,"#e5b0ff","#f78a5d"]))
    box(x,y,1,1,wood)
save("herb_bloom")
canvas(54,20)
d.polygon([(1,2),(16,9),(1,18),(4,10)],"#142f42")
d.ellipse((10,3,51,16),"#142f42")
d.polygon([(20,5),(17,0),(31,5),(21,18),(29,14)],"#142f42")
d.arc((15,5,48,16),185,320,"#396475",2)
disc(46,8,1,"#7a9d9b")
save("stream_fish")
canvas(18,32)
box(8,0,2,32,ink)
for y in range(3,29):
    w=round(7*sin((y-3)*pi/26)**.7)
    box(8-w,y,2*w+2,1,ink)
    if w>1:
        box(9-w,y,2*w,1,"#a9362a" if y<16 else "#8fa9b1")
        box(9-w,y,w+2,1,"#f45a3c" if y<16 else "#fdf0d9")
box(5,9,2,4,"#ffce9b")
save("cork")
canvas(44,44)
for y in range(9,41,6):
    w=9+(y-9)//5
    box(22-w,y,w*2,6,steel[0])
    box(23-w,y,w*2-2,5,steel[1])
    box(23-w,y,w*2-2,1,steel[2])
    box(24-w,y,4,4,steel[2])
    box(20+y%7,y,1,5,steel[0])
plank(5,8,34)
plank(3,37,38)
save("fire_bowl")
canvas(44,50)
d.ellipse((9,43,38,49),shadow)
for y in range(6):
    x=19+round(4*sin(y*.7))
    plank(x,14+y*5,8+y)
for side in [-1,1]:
    for slope in [0.1,0.5,1.1]:
        for i in range(19):
            x=22+round(side*i/(1+slope*.7))
            y=13+round(i*i*.04+i*slope-i*.87)
            h=6-i%3
            box(x,y,2,h,"#173f39")
            box(x,y,1,h-2,"#36774c")
            box(x,y,1,1,"#93b956")
save("palm")
