"""Make the labelled delivery sheet and native-pixel 4x review proofs."""
from PIL import Image, ImageDraw, ImageFont
from draw import ART, HD, WORK, GOODS

NEAR=Image.Resampling.NEAREST
FONT=ImageFont.load_default(size=13)
SMALL=ImageFont.load_default(size=11)
BG='#262532'; SLOT='#333945'; RULE='#53636e'; TEXT='#f3e6c5'

def load(p):
    with Image.open(p) as im: return im.convert('RGBA')
def scale(im,n): return im.resize((im.width*n,im.height*n),NEAR)
def center(dst,im,box):
    x,y,w,h=box; dst.alpha_composite(im,(x+(w-im.width)//2,y+(h-im.height)//2))
def tile(name,seed):
    strip=load(HD/'tiles'/f'{name}.png'); out=Image.new('RGBA',(24,24))
    out.paste(strip.crop(((seed%4)*24,0,(seed%4+1)*24,24)))
    return out
def slot(im,box):
    x,y,w,h=box; ImageDraw.Draw(im).rectangle((x,y,x+w-1,y+h-1),fill=SLOT,outline=RULE)

def contact():
    # Each source pixel shown at exactly 3x. The bottom row compares existing goods.
    names=GOODS+['grain','ale','spices','salt','gems','cloth','tobacco']
    out=Image.new('RGBA',(730,60+len(names)*104),BG); d=ImageDraw.Draw(out)
    d.text((12,8),'Merchant\'s Mile / HD run 10',font=ImageFont.load_default(size=22),fill=TEXT)
    d.text((12,38),'Sea goods, 3x native pixels  |  comparison rows: existing goods',font=SMALL,fill='#b2bab0')
    for i,n in enumerate(names):
        y=60+i*104
        if i==9: d.line((10,y-3,720,y-3),fill='#9ba8a6',width=2)
        d.text((12,y+48),n,font=FONT,fill=TEXT)
        for x,w,kind in [(114,80,'icons'),(200,112,'items'),(318,86,'pickups')]:
            box=(x,y,w,98); slot(out,box)
            path=(HD/'pickups' if kind=='pickups' else ART/kind)/f'{n}.png'
            center(out,scale(load(path),3),box)
        for j,ground in enumerate(('grass','road','sand','town_floor')):
            x=410+j*78
            out.alpha_composite(scale(tile(ground,i+j),3),(x,y+13))
            center(out,scale(load(HD/'pickups'/f'{n}.png'),3),(x,y+13,72,72))
    out.convert('RGB').save(HD/'contact_sheet_run10.png')

def all_goods():
    names=[p.stem for p in sorted((ART/'icons').glob('*.png'))]
    out=Image.new('RGBA',(4*320,10*160+36),BG); d=ImageDraw.Draw(out)
    d.text((10,8),'All 40 goods / 4x trade icon, Pack slot, ground pickup',font=FONT,fill=TEXT)
    for i,n in enumerate(names):
        x=(i%4)*320; y=36+(i//4)*160
        d.text((x+5,y+3),n,font=FONT,fill=TEXT)
        for box,folder in [((x+5,y+25,72,132),ART/'icons'),((x+80,y+25,134,132),ART/'items'),((x+218,y+25,98,132),HD/'pickups')]:
            slot(out,box); center(out,scale(load(folder/f'{n}.png'),4),box)
    out.convert('RGB').save(WORK/'all_40_goods_4x.png')

def terrain():
    out=Image.new('RGBA',(9*120,4*120+32),BG); d=ImageDraw.Draw(out)
    d.text((8,8),'Ground pickups / 4x',font=FONT,fill=TEXT)
    for row,ground in enumerate(('grass','road','sand','town_floor')):
        d.text((5,32+row*120),ground,font=SMALL,fill=TEXT)
        for col,n in enumerate(GOODS):
            x=col*120; y=46+row*120
            out.alpha_composite(scale(tile(ground,col),4),(x+12,y))
            center(out,scale(load(HD/'pickups'/f'{n}.png'),4),(x+24,y+12,72,72))
            d.text((x+4,y+95),n,font=SMALL,fill=TEXT)
    out.convert('RGB').save(WORK/'terrain_4x.png')

if __name__=='__main__': contact(); all_goods(); terrain()
