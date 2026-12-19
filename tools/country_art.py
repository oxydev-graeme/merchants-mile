"""Generate Merchant's Mile garden and modular estate sprites."""
from PIL import Image, ImageDraw
from random import Random
from pathlib import Path
root = Path(__file__).resolve().parents[1]/'art/interiors'
rng = Random(83)
r = rng.randint
def canvas(w,h):
    global im,d
    im=Image.new('RGBA',(w,h))
    d=ImageDraw.Draw(im)
def box(x,y,w,h,c):
    d.rectangle((x,y,x+w-1,y+h-1),'#'+c)
def oval(x,y,w,h,c):
    d.ellipse((x,y,x+w-1,y+h-1),'#'+c)
def bush(x,y):
    oval(x-10,y-6,21,10,'28453a')
    for _ in range(14):
        a,b=x+r(-8,5),y+r(-9,0)
        oval(a,b,6,5,'406331')
        box(a+1,b,3,2,rng.choice(['719538','94ae49','598439']))
        if r(0,6)==0:box(a+2,b,2,2,'ffc77a')
canvas(240,200)
box(5,16,230,179,'493634')
box(4,12,232,179,'51713b')
box(7,16,226,171,'82a74c')
for _ in range(340):
    x,y=r(8,218),r(17,178)
    oval(x,y,r(6,15),r(3,9),rng.choice(['799f46','91b351','85ab4e']))
for _ in range(620):
    x,y=r(9,230),r(22,184)
    box(x,y,r(1,3),1,'678d3f')
    box(x+1,y-1,1,1,rng.choice(['b6cc5b','f5e39b','a8c254']))
for i in range(10):
    oval(108+r(-2,2),77+i*11,22,13,'c19a5e')
    oval(110+r(-2,2),77+i*11,18,10,'e1be7e')
for x in range(12,234,7):
    bush(x,13+r(-3,6))
    if abs(x-120)>22:bush(x,189+r(-2,4))
for y in range(22,190,8):
    bush(8,y)
    bush(231,y)
im.save(root/'grounds.png')
canvas(240,80)
for i in range(6):
    x=i*40
    c=['ac4840','bd673b','5d7194','834861','546878','469690'][i]
    oval(x+1,55,38,9,'30263780')
    box(x+3,26,34,32,'482c32')
    box(x+5,29,30,26,'efc580' if i!=5 else '82c4b1')
    for a in [5,15,24,33]:box(x+a,30,2,26,'815139')
    box(x+7,7,6,20,'734443')
    box(x+6,6,8,3,'b46c50')
    for j in range(22):
        w=min(20,j+4)
        box(x+20-w,j+11,w*2,4,'492e38')
        box(x+21-w,j+11,w*2-2,2,c)
        if j%4==0:
            box(x+21-w,j+11,w*2-2,1,'ffc273' if i<2 else '95b7b4')
    for a in [7,26]:
        box(x+a,39,7,10,'4c3240')
        box(x+a+1,40,5,7,'ffdf83')
        box(x+a+3,40,1,8,'96523b')
        box(x+a-1,48,9,2,'bd7349')
    box(x+15,37,10,21,'432d31')
    box(x+17,39,6,17,'97513b')
    box(x+21,47,1,2,'ffe692')
    box(x+13,56,14,3,'d39c65')
    oval(x+16,23,8,8,'492e38')
    oval(x+17,24,6,6,'ffd375')
    box(x+19,23,2,8,'724046')
    bush(x+9,57)
im.save(root/'wings.png')
canvas(16*8,24)
for i in range(8):
    x=i*16
    coat=['fff3cd','b98559','f6e3c3','934834','b88154','faf2de','91a943','db8849'][i]
    oval(x,20,16,4,'21263866')
    h=[4,7,8,9,7,6,3,6][i]
    y=20-h
    for a in [4,10]:box(x+a,y+3,2,h-1,'5a3933')
    oval(x+1,y,12,h,'473338')
    oval(x+2,y,10,h-1,coat)
    if i==6:
        for a in [7,11]:oval(x+a,y-2,4,4,coat)
        continue
    if i in [1,3,4,5,7]:
        for a in [8,12]:box(x+a,y-7,2,4,'694037')
    if i==4:
        for a in [8,12]:box(x+a-1,y-9,1,4,'ddba89')
    box(x+8,y-4,6,7,coat)
    box(x+10,y,6,3,'dbb383' if i else 'ffb941')
    box(x+12,y-3,1,2,'231c29')
    if i==0:box(x+9,y-6,4,2,'d44338')
    if i==2:oval(x+9,y-4,6,6,'60404a')
    if i in [5,7]:oval(x,y-4,4,8,coat)
im.save(root/'critters.png')

# Riverbank, pond and coast use different plants and bed colours.
for kind,bank,light,water,deep in [
    ('Pond','354635','96b859','4fa594','193348'),
    ('River','354c36','d2ae56','548fa0','1a374e'),
    ('Sea','584347','ebcc99','448eaa','142b4a')]:
    canvas(240,200)
    def mix(a,b,t):
        return ''.join('%02x'%round(int(a[j:j+2],16)*(1-t)+int(b[j:j+2],16)*t) for j in (0,2,4))
    for y in range(200):
        box(0,y,240,1,mix(water,deep,y/199))
    for i in range(360):
        x,y=r(0,239),r(0,199)
        box(x,y,r(1,17),r(1,2),mix(water,deep,min(1,max(0,y/199+r(-15,15)*0.01))))
    for j in range(3):
        for i in range(90):
            x=r(0,240)
            y=r(-9,6)+j*4+int(5*abs(x-105)/90)
            oval(x-10,y,20,7,['87bcab','65978c',bank][j])
    for i in range(34):
        x=r(0,240)
        if kind!='Sea':bush(x,r(-6,8))
        else:oval(x-10,r(-10,4),21,14,light)
    for i in range(21):
        x=r(4,232)
        y=r(11,38)
        if kind=='Pond':
            oval(x-6,y,14,8,'286455')
            oval(x-6,y-2,14,8,'58904c')
            oval(x-5,y-2,11,5,'99b954')
            box(x,y+1,3,1,'437345')
            if i%4==0:
                oval(x-2,y-5,6,5,'dc6683')
                box(x-1,y-6,2,4,'ffd1ce')
                box(x+1,y-4,2,2,'ffe5a6')
        else:
            oval(x-6,y-1,12,4,'b0d5bf')
            oval(x-5,y-6,10,8,'40505b')
            oval(x-4,y-6,8,5,'82958c')
    for x in range(0,240,4):
        y=178+int(18*(1-abs(120-x)/120))+r(-4,4)
        oval(x-8,y-1,21,28,bank)
        oval(x-6,y+2,17,22,light)
        oval(x-3,y+3,9,3,'ba9e74' if kind=='Sea' else '6d9038')
        if abs(x-110)>70 and kind!='Sea':
            for j in range(5):
                h=r(6,25)
                d.line((x,y+5,x+r(-6,6),y-h),'#'+rng.choice(['547433','a4bf53','325437']),2)
            if x%3==0:
                box(x,y-28,1,31,'69963b')
                box(x-1,y-28,3,9,'804830')
                box(x,y-28,1,7,'b26d3d')
    im.save(root/('bank_'+kind.lower()+'.png'))
