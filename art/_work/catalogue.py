"""Rebuild the native artwork and the labelled review board."""
import sys
sys.dont_write_bytecode = True
from atelier import *
from PIL import ImageFont
import terrain, travellers, settlement, goods, transports, camp

def palette():
    swatch=blank(len(PIGMENTS),1)
    for x,(k,_,_) in enumerate(PIGMENTS):
        dot(swatch,x,0,k)
    save(swatch,'','palette')
    text=['# Frontier daylight palette','','The palette strip runs left to right in the order below. Each swatch occupies one opaque pixel. The same 32 sRGB colours serve terrain, buildings, figures and cargo. Sprites and icons also use full transparency.','','| Pixel (x) | Colour | Hex |','|---:|---|---|']
    text += [f'| {i} | {name} | `#{rgb.upper()}` |' for i,(_,name,rgb) in enumerate(PIGMENTS)]
    (ROOT/'PALETTE.md').write_text('\n'.join(text)+'\n')

def sheet():
    W=1264
    im=blank(W,2224,'W')
    pen=ImageDraw.Draw(im)
    pen.fontmode='1'
    def font(name,sz):
        return ImageFont.truetype('/usr/share/fonts/truetype/dejavu/'+name+'.ttf',sz)
    serif=font('DejaVuSerif',41)
    heading=font('DejaVuSerif',25)
    mono=font('DejaVuSansMono',14)
    small=font('DejaVuSansMono',12)
    def txt(x,y,s,f=mono,c='K',anchor='lt'):
        pen.text((x,y),s,font=f,fill=PAL[c],anchor=anchor)
    def section(y,title,caption):
        txt(28,y,title,heading)
        txt(W-28,y+6,caption,small,'R','rt')
        line(im,[(28,y+34),(W-29,y+34)],'s')
    def display(folder,name,x,y,center=False,bottom=False):
        with Image.open(ROOT/folder/(name+'.png')) as a:
            a=a.resize((a.width*4,a.height*4),Image.Resampling.NEAREST)
            im.alpha_composite(a,(x-a.width//2 if center else x,y-a.height if bottom else y))
    rect(im,(0,0,W,100),'J')
    txt(28,14,'FRONTIER  /  TRADING RPG',small,'P')
    txt(28,39,'Art fieldbook',serif,'W')
    txt(W-28,18,'DAYLIGHT PALETTE   /   32 COLOURS',small,'P','rt')
    display('','palette',W-28-128,43)
    for i,(k,_,_) in enumerate(PIGMENTS):
        rect(im,(W-28-320+i*10,42,W-29-320+(i+1)*10,61),k)
    txt(W-28,75,'PIXEL SCALE   4:1',small,'I','rt')
    section(119,'Terrain','18 STRIPS   /   FOUR 16 × 16 VARIANTS EACH')
    order='deep_water water bog_water sand desert_sand swamp grass tall_grass flowers forest_floor tree cactus hills rock mountain road bridge town_floor'.split()
    for i,name in enumerate(order):
        col,row=i%3,i//3
        x,y=28+col*407,166+row*75
        if name in ('tall_grass','flowers','tree','rock','cactus'):
            rect(im,(x,y,x+255,y+63),'h')
        display('tiles',name,x,y)
        parts=name.split('_')
        for j,p in enumerate(parts):
            txt(x+267,y+26+j*16-(len(parts)-1)*8,p,mono,'D')
    section(627,'Town square','SIX TOWN SPRITES   /   MERCHANT SHOWN FOR SCALE')
    settlement_row = [('player',104), ('market_stall',188), ('house',188),
                      ('inn',254), ('lamp_post',130), ('notice_board',182), ('well',164)]
    xx=28
    for name,width in settlement_row:
        rect(im,(xx,675,xx+width-3,851),'I')
        center=xx+(width-2)//2
        display('sprites',name,center,847,True,True)
        txt(center,862,name,small,'D','mt')
        xx+=width
    section(903,'Trade goods','15 ICONS   /   16 × 16')
    for i,name in enumerate(goods.GOODS):
        x=68+80*i
        display('icons',name,x,1020,True,True)
        txt(x,1035,name,small,'D','mt')
    section(1080,'Travellers & creatures','STANDING POSE   /   WALK CYCLES FACING DOWN · LEFT · RIGHT · UP')
    for i,name in enumerate(travellers.ACTORS):
        x=29+i*202
        rect(im,(x,1130,x+197,1472),'I')
        display('sprites',name,x+98,1201,True,True)
        display('sprites',name+'_walk',x+98,1211,True)
        txt(x+98,1480,name,small,'D','mt')
        txt(x+98,1497,name+'_walk',small,'R','mt')
    section(1535,'Stable','MERCHANT FOR SCALE   /   DOWN · LEFT · RIGHT · UP')
    for i,name in enumerate(transports.SIZES):
        x=28+i*303
        center=x+149
        rect(im,(x,1584,x+298,1916),'I')
        display('sprites','player',center-55,1652,True,True)
        display('sprites',name,center+29,1652,True,True)
        display('sprites',name+'_walk',center,1660,True)
        txt(center,1920,name,small,'D','mt')
        txt(center,1937,name+'_walk',small,'R','mt')
    section(1970,'Built camp','WALL SAMPLES   /   3 × 2 TILES ON A 16 PX GRID')
    for i,name in enumerate(('campfire', 'campfire_out', 'tent', 'chest')):
        x=28+i*125
        rect(im,(x,2018,x+121,2169),'I')
        display('sprites',name,x+61,2158,True,True)
        txt(x+61,2181,name,small,'D','mt')
    for i,name in enumerate(('palisade', 'stone_wall')):
        x=528+i*354
        rect(im,(x,2018,x+350,2169),'I')
        display('sprites',name,x+53,2164,True,True)
        for row in range(2):
            for col in range(3):
                display('sprites',name,x+123+64*col,2100+64*row,bottom=True)
        txt(x+175,2181,name,small,'D','mt')
    return im

if __name__=='__main__':
    terrain.build()
    settlement.build()
    travellers.build()
    transports.build()
    camp.build()
    goods.build()
    palette()
    save(sheet(),'','contact_sheet')
