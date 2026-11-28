"""In-memory 3x play-scale proof. Supply an output path for visual review."""
import sys
sys.dont_write_bytecode=True
from atelier import *
from random import Random
import terrain, travellers

def proof():
    out=blank(16*8*3,16*4*6+64,'W')
    objects={'tree','rock','cactus','flowers','tall_grass'}
    grounds=['grass','forest_floor','swamp','desert_sand']
    for i,name in enumerate(terrain.NAMES):
        rng=Random(name)
        with Image.open(ROOT/'tiles'/(name+'.png')) as strip:
            for y in range(4):
                for x in range(8):
                    a=rng.randrange(4)*16
                    position=(128*(i%3)+16*x,64*(i//3)+16*y)
                    if name in objects:
                        with Image.open(ROOT/'tiles'/(grounds[x//2]+'.png')) as base:
                            u=rng.randrange(4)*16
                            out.paste(base.crop((u,0,u+16,16)),position)
                    out.alpha_composite(strip.crop((a,0,a+16,16)),position)
    y=16*4*6
    with Image.open(ROOT/'tiles/town_floor.png') as paving:
        for row in range(4):
            for col in range(out.width//16):
                u=rng.randrange(4)*16
                out.paste(paving.crop((u,0,u+16,16)),(col*16,y+row*16))
    xx=3
    for name in travellers.ACTORS:
        with Image.open(ROOT/'sprites'/(name+'.png')) as actor:
            out.alpha_composite(actor,(xx,y+48-actor.height))
        xx+=26
    for name in ('inn','house','market_stall','well','notice_board','lamp_post','player'):
        with Image.open(ROOT/'sprites'/(name+'.png')) as sprite:
            out.alpha_composite(sprite,(xx,y+48-sprite.height))
            xx+=sprite.width+7
    return out.resize((out.width*3,out.height*3),Image.Resampling.NEAREST)

if __name__=='__main__':
    proof().save(sys.argv[1])
