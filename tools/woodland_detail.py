"""Build the fine pixel grid used by woodland and estate scenes."""
from pathlib import Path
from random import Random
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / 'art/hd/woodland'
ink, wood, oak, gold = '291f2d','583438','925442','efb864'
r = Random(816)
def start(w,h):
    global im,d
    im = Image.new('RGBA',(w,h))
    d = ImageDraw.Draw(im)
def box(x,y,w,h,c):
    d.rectangle((x,y,x+w-1,y+h-1),'#'+c)
def oval(x,y,w,h,c):
    d.ellipse((x,y,x+w-1,y+h-1),'#'+c)
def poly(c,*pts):
    d.polygon(pts,fill='#'+c)
def line(c,w,*pts):
    d.line(pts,fill='#'+c,width=w)
def leaves(x,y,n):
    for _ in range(n):
        a,b=x+r.randrange(-6,7),y+r.randrange(-4,5)
        oval(a-2,b-2,6,6,'233638')
        oval(a-2,b-3,5,5,r.choice(['435737','546b36','53754a']))
        box(a-1,b-3,2,1,r.choice(['a4ad59','74904a']))
def window(x,y,w,h,lit):
    box(x-2,y-2,w+4,h+4,ink)
    box(x-1,y-1,w+2,h+2,oak)
    box(x,y,w,h,'412739')
    for row in range(2):
        for col in range(2):
            a,b=x+1+col*w//2,y+1+row*h//2
            box(a,b,w//2-2,h//2-2,'da7642' if lit else '344453')
            box(a,b+2,w//2-3,h//2-4,'ffd577' if lit else '57717a')
            line('fff4ba' if lit else '899c98',1,(a,b+3),(a+3,b))
    box(x-3,y+h+1,w+6,4,wood)
    box(x-3,y+h+1,w+6,1,'e1ae78')
def roof(x,y,w,h,pal):
    mid=x+w//2
    for j in range(h):
        span=int((j+1)*w/(2*h))
        box(mid-span,y+j,2*span+1,1,pal[1])
        if j%6==0:
            box(mid-span,y+j,2*span+1,1,pal[0])
        elif j%6==1:
            box(mid-span,y+j,2*span+1,1,pal[2])
        for i in range(mid-span,mid+span):
            if (i+j//6*4)%9==0 or r.random()<0.045:
                box(i,y+j,1,1,pal[0])
    for sign in [-1,1]:
        end=mid+sign*w//2
        line(ink,6,(mid,y),(end,y+h))
        line(pal[2],3,(mid,y-1),(end,y+h-1))
    box(x-2,y+h,w+5,6,ink)
    box(x-2,y+h,w+5,2,pal[2])
    box(x,y+h+3,w,1,wood)
def house(i):
    start(120,240)
    old=i==6
    pal=[('652e38','a74439','dd7850'),('783a32','b96737','eea257'),
         ('303347','4c5981','849abd'),('4f2c42','784259','b66878'),
         ('2f3547','445970','88918b'),('26504e','34847d','95d5b3'),
         ('2d243d','52445f','93758a')][i]
    oval(2,158,116,29,'19172875')
    for x in ([15,87] if old else [22]):
        box(x,26,15,66,ink)
        for j in range(12):
            box(x+2,27+j*5,11,4,r.choice([wood,oak,'7d5150']))
            box(x+3+j%2*5,27+j*5,1,4,wood)
        box(x-3,23,21,7,ink)
        box(x-2,23,19,3,'a98275')
    box(9,87,102,87,ink)
    box(12,94,96,76,'a68073' if old else 'e1b87e')
    for j in range(11):
        for x in range(13+j%2*5,100,11):
            box(x,100+j*6,9,5,r.choice(['ac8e7b','baa18b','97786a'] if old else ['dbab71','efc386','e6b47a']))
    for x in [11,39,76,104]:
        box(x,96,5,74,wood)
        box(x,98,1,69,oak)
    for y in [101,128,161]:
        box(10,y,100,5,wood)
        box(11,y,98,1,'bb845d')
    for x in [19,85]:
        window(x,107,16,16,not old)
        window(x,136,16,20,not old or x==85)
    roof(5,34,110,60,pal)
    for x in [23,83]:
        box(x-4,72,22,23,wood)
        window(x,74,14,14,not old)
        roof(x-7,55,28,15,pal)
    poly(ink,(33,100),(60,49),(87,100),(83,103),(37,103))
    poly('976955',(39,98),(60,60),(81,98))
    for side in [-1,1]:
        line(oak,5,(60,52),(60+side*26,100))
        line('d2a171',2,(60,51),(60+side*26,99))
    oval(49,72,23,23,ink)
    oval(51,74,19,19,'567782' if old else gold)
    for a in [0,1]:
        box(52+7*a,82-7*a,17-14*a,3+14*a,wood)
    window(50,104,20,18,False)
    oval(44,127,33,32,ink)
    box(44,142,33,30,ink)
    oval(47,131,27,26,oak)
    for j in range(5):
        box(48+j*5,141,4,27,wood if old else '844032')
        box(48+j*5,143,1,24,'ab7151')
    for y in [143,162]:
        box(48,y,24,2,ink)
    oval(65,151,4,4,gold)
    for j in range(3):
        box(43-j*3,169+j*4,35+j*6,4,'5a4750')
        box(43-j*3,169+j*4,35+j*6,2,'b6967c')
    if old:
        line('60443e',3,(17,140),(36,153))
        for x,y,length in [(11,98,47),(31,96,17),(105,97,30),(79,94,15),(49,49,20)]:
            for j in range(0,length,4):
                leaves(x+r.randint(-2,2),y+j,4)
        for x in [10,33,91,106]:
            leaves(x,169,22)
    else:
        for x in [16,99]:
            leaves(x,165,25)
            for j in range(5):
                oval(x+r.randrange(-6,6),r.randrange(157,165),3,3,'f49a6a')
    return im

wings=Image.new('RGBA',(720,240))
for idx in range(6):
    wings.paste(house(idx),(idx*120,0))
wings.save(OUT/'estate_detail.png')
house(6).save(OUT/'manor.png')
house(6)
# A copper observatory with a tall slate tower.
box(6,56,40,112,ink)
box(9,57,34,108,'6a6573')
for j in range(17):
    for x in [10,21,32]:
        box(x,60+j*6,10,5,r.choice(['8a7d7c','938582','746875']))
for y in [62,112,149]:
    box(6,y,40,5,wood)
    box(6,y,40,2,'cd9661')
roof(4,7,44,49,('245053','377578','8cb1a0'))
for x in [13,28]:
    window(x,120,10,22,False)
oval(10,72,32,32,ink)
oval(12,74,28,28,'deac71')
for j in range(12):
    import math
    box(25+round(11*math.cos(j*math.pi/6)),87+round(11*math.sin(j*math.pi/6)),2,2,wood)
line(ink,2,(20,81),(26,88),(33,88))
leaves(17,157,24)
im.save(OUT/'manor_clock.png')
house(6)
# A low glass-roofed garden room with climbing roses.
box(0,0,120,47,'00000000')
roof(5,46,110,47,('4d2936','91443c','cb7a50'))
for j in range(4):
    box(72+j*11,108,11,52,wood)
    window(73+j*11,111,10,42,False)
poly(ink,(66,109),(78,79),(108,79),(119,109))
for j in range(4):
    a=79+j*7
    b=69+j*12
    poly('558880',(a,81),(a+5,81),(b+10,106),(b,106))
    line('a4cebb',1,(a,82),(b+1,104))
for x in [76,85,97,109]:
    leaves(x,156,16)
    for j in range(5):
        oval(x+r.randint(-4,4),r.randint(149,157),3,3,'e38b86')
im.save(OUT/'manor_glass.png')
start(96,32)
for k in range(2):
    x=24+k*48
    oval(x-20,9,42,20,'152f487d')
    oval(x-19,6,39,20,'224740')
    oval(x-18,5,37,18,'508548')
    oval(x-15,5,31,15,'86ad51')
    for j in range(6):
        line('b1c963',1,(x,14),(x+round(14*math.cos(j)),14+round(6*math.sin(j))))
    poly('00000000',(x,14),(x+22,15),(x+18,24))
    if k:
        for j in range(7):
            oval(x-10+round(5*math.cos(j)),6+round(3*math.sin(j)),6,5,'f6c3cf')
        oval(x-7,7,5,4,'ffdf8c')
im.save(OUT/'waterlilies.png')
start(96,72)
for x,y in [(17,19),(77,22),(47,6)]:
    oval(x-14,58,29,10,'17182b88')
    poly(ink,(x-13,63),(x-10,y+6),(x-3,y),(x+8,y+4),(x+12,62))
    poly('62596c',(x-11,60),(x-8,y+7),(x-3,y+2),(x+6,y+5),(x+9,60))
    poly('958897',(x-10,55),(x-8,y+7),(x-2,y+3),(x+3,y+6),(x,49))
    line('34414b',4,(x,y+12),(x-5,y+19),(x+4,y+25),(x,y+33))
    line('9aebcb',1,(x,y+12),(x-5,y+19),(x+4,y+25),(x,y+33))
    leaves(x-6,58,9)
im.save(OUT/'standing_stones.png')

def eye(x,y):
    oval(x-1,y-1,5,5,'f2d5ae')
    oval(x,y,4,4,'1d1721')
    box(x,y,1,1,'ffffff')
def rabbit(frame):
    start(40,36)
    hop=frame==2
    y=15 if hop else 17
    for x,lean in [(20,-8),(25,4 if frame!=1 else -3)]:
        a=x+lean
        poly('765348',(x-2,y+3),(a-3,5),(a,1),(a+3,4),(x+4,y+4))
        line('f0d5ab',5,(a,5),(x+1,y+2))
        line('db9384',2,(a,5),(x+1,y))
    oval(1,y+5,9,8,'c8a285')
    oval(1,y+4,7,6,'fff7d7')
    oval(6,y+1,23,16,'815649')
    oval(7,y,21,15,'cfaa83')
    oval(9,y+1,14,11,'eed0a0')
    oval(16,y+7,14,8,'fff2cc')
    if hop:
        line('ecd0a9',4,(12,26),(4,32))
        line('fff3d1',3,(24,27),(34,30))
    else:
        oval(9,29,13,6,'a77b62')
        oval(12,30,10,4,'f2d6b0')
        oval(23,28,6,7,'f9e3bf')
    oval(18,y-5,17,16,'a27a65')
    oval(19,y-5,15,14,'eed3ac')
    oval(20,y-4,7,9,'d9b68d')
    oval(26,y+2,11,7,'fff3d6')
    eye(28,y-1)
    box(35,y+3,3,2,'915451')
    for j in range(3):
        box(11+j*3,y+3+j%2,2,1,'f9e2c0')
    return im
rabbits=Image.new('RGBA',(120,36))
for idx in range(3):
    rabbits.paste(rabbit(idx),(idx*40,0))
rabbits.save(OUT/'rabbit_detail.png')

def beast(i,pose):
    start(48,72)
    oval(2,61,44,9,'221a304b')
    if i==6:
        # Pond frog, tucked legs and raised eyes.
        for x in [9,28]:
            oval(x,49,13,14,'314936')
            oval(x+1,49,11,11,'65983f')
            box(x,61,10,2,'b4c760')
        oval(13,45,24,18,'4d8035')
        oval(16,51,18,11,'e3cd75')
        oval(12,42,27,13,'88ae41')
        for x in [16,30]:
            oval(x-2,39,9,9,'92ab43')
            eye(x,41)
        line('4b4c32',1,(15,50),(25,52),(36,50))
        return im
    if i==0:
        for x in [19,26]:
            box(x,52,2,11,'ce7937')
            box(x,62,6,2,gold)
        poly('614742',(16,44),(2,32),(7,50),(18,54))
        oval(8,39,29,20,'bd9164')
        oval(9,38,27,18,'fae4b0')
        oval(12,42,17,11,'d5b580')
        oval(15,42,15,8,'fff2ce')
        y=29+pose*4
        for j in range(3):
            oval(28+j*4,y-4+j%2,6,8,'bb3233')
        oval(26,y,15,18,'ffedc1')
        oval(36,y+11,4,8,'b93530')
        poly(gold,(39,y+6),(47,y+9),(39,y+11))
        eye(34,y+4)
        return im
    dark,mid,hi=[('72412f','b16c40','e2aa68'),('754e41','b68b68','e6c49a'),
                 ('907264','d4be9e','fff2cb'),('472a30','884733','bf7146'),
                 ('68362a','ae6037','e09a5d'),('82748a','c0bcd0','fff7df'),
                 ('','',''),('6f3728','c86c30','f6a657')][i]
    fox=i in [5,7]
    deer=i==4
    y=42 if fox else (30 if deer or i==3 else 36)
    if fox:
        poly(dark,(20,55),(11,58),(3,54),(0,43),(1,33+pose*6),(7,41),(15,43))
        poly(mid,(18,51),(11,55),(4,51),(1,38+pose*4),(8,43),(15,44))
        poly(hi,(2,37+pose*4),(11,44),(6,44),(9,49),(3,46))
    else:
        line(dark,4,(11,y+4),(5,y+10),(3,y+19+pose*3))
    for j,x in enumerate([10,16,27,32]):
        foot=x+(-3 if j==0 else 2 if j==2 else 0)
        line(dark,4,(x,y+10),(foot,62))
        line(mid,2,(x,y+11),(foot,59))
        box(foot-1,61,5,3,ink)
    oval(9,y,26,17,dark)
    oval(9,y-1,25,15,mid)
    oval(10,y,20,8,hi)
    oval(21,y+9,13,6,'f7deb2')
    if deer:
        for j in range(7):
            box(12+j*2,y+2+j%3,2,1,'ffe0a9')
    if i==2:
        for j in range(12):
            x=7+j%6*4
            b=y-3+j//6*7+j%2
            oval(x,b,10,10,mid)
            oval(x,b,9,8,hi)
    head=y-6 if fox else y-10
    if deer and pose:
        head=44
    line(dark,12,(30,y+7),(35,head+6))
    line(mid,9,(30,y+5),(35,head+6))
    if i==3:
        line(ink,4,(26,y+2),(32,head-2),(40,head))
    if deer or i==1:
        for x in [32,39]:
            line('754633',2,(x,head+1),(x-3,head-9),(x-2,head-15))
            if deer:
                line('b58151',2,(x-3,head-7),(x-7,head-11),(x-7,head-15))
    for x in [29,38]:
        poly(dark,(x-1,head+5),(x-2,head-8),(x+6,head+2))
        poly('e3a08a',(x,head+2),(x-1,head-5),(x+4,head+2))
    oval(27,head,16,15,dark)
    oval(28,head,15,13,hi if i!=2 else wood)
    poly(mid,(28,head+6),(34,head+1),(43,head+6),(46,head+11),(34,head+11))
    poly('fff1d1',(27,head+7),(36,head+10),(46,head+10),(33,head+17))
    eye(36,head+4)
    box(43,head+9,4,3,ink)
    if i==3:
        # Long face, forelock and a dark muzzle.
        poly(mid,(31,head+3),(42,head+2),(47,head+18),(40,head+20),(30,head+11))
        line(hi,3,(39,head+3),(44,head+16))
        oval(38,head+14,10,7,dark)
        box(44,head+16,2,2,ink)
        poly(ink,(27,head-1),(40,head),(32,head+6),(33,head+3),(26,head+7))
        eye(35,head+5)
        line(ink,3,(9,y+2),(4,y+7),(3,y+23),(1,y+27))
    if i==2:
        for j in range(4):
            oval(27+j*3,head-2+j%2,8,6,hi)
        oval(31,head+5,14,11,'675049')
        oval(36,head+11,10,6,'a88878')
        eye(35,head+5)
    if i==1:
        poly(hi,(37,head+11),(43,head+13),(39,head+23),(39,head+19),(36,head+21))
    if i==7:
        box(29,head+14,7,2,'167277')
        box(34,head+16,3,3,gold)
    return im
animals=Image.new('RGBA',(384,144))
for pose in range(2):
    for idx in range(8):
        animals.paste(beast(idx,pose),(idx*48,pose*72))
animals.save(OUT/'estate_animals.png')
