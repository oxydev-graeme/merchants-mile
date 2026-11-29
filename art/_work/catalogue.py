"""Rebuild the native artwork and the labelled review board."""
import json
import os
import sys
sys.dont_write_bytecode = True
from atelier import *
from PIL import ImageFont
import terrain, travellers, settlement, goods, transports, camp, items, foraging
import round7_people, round7_props, round7_town

PACK_SLOT = '#2a303c'


def tile_patch(im, tile_strip, rows, origin=(0, 0)):
    for row, variants in enumerate(rows):
        for col, v in enumerate(variants):
            tile = tile_strip.crop((16*v, 0, 16*(v+1), 16))
            im.paste(tile, (origin[0] + 16*col, origin[1] + 16*row))


def forest_sample():
    im = blank(96, 104)
    with Image.open(ROOT/'tiles/forest_floor.png') as forest_floor:
        tile_patch(im, forest_floor, [
            (0,2,1,3,2,1), (3,1,0,2,3,1), (2,0,3,1,0,2), (0,3,1,2,1,3),
            (3,1,2,1,2,0), (1,2,3,0,3,1), (2,0,1,3,2,0),
        ])
    with (Image.open(ROOT/'sprites/tree_large.png') as oak,
          Image.open(ROOT/'sprites/pine.png') as pine,
          Image.open(ROOT/'sprites/player.png') as player):
        for variants, index, x, base in (
            (pine,1,66,40), (oak,1,3,43), (pine,2,52,50),
            (oak,0,19,57), (oak,2,72,63), (oak,2,3,74),
            (player,0,61,81), (pine,0,69,87), (oak,1,33,91),
        ):
            width = player.width if variants is player else variants.width//3
            sprite = variants.crop((index*width, 0, (index+1)*width, variants.height))
            im.alpha_composite(sprite, (x, base-sprite.height))
    return im


def foraging_sample(ground):
    im = blank(144, 64)
    with Image.open(ROOT/'tiles'/f'{ground}.png') as floor:
        tile_patch(im, floor, (
            (0,2,1,3,2,1,0,3,2), (3,1,0,2,3,1,2,1,0),
            (2,0,3,1,0,2,1,0,3), (0,3,1,2,1,3,0,2,1),
        ))
    for name, placements in (
        ('tree', ((0,0,0), (1,8,1))),
        ('tall_grass', ((0,1,0), (2,3,2), (1,7,3), (3,5,0))),
        ('flowers', ((0,1,2), (1,7,0), (3,0,3))),
        ('berry_bush', tuple((i, 2+i, 1) for i in range(4))),
        ('berry_bush_bare', tuple((i, 2+i, 3) for i in range(4))),
    ):
        with Image.open(ROOT/'tiles'/f'{name}.png') as strip:
            for variant, x, y in placements:
                left = 16 * variant
                im.alpha_composite(strip.crop((left, 0, left+16, 16)), (16*x, 16*y))
    with Image.open(ROOT/'sprites/player.png') as player:
        im.alpha_composite(player, (115, 31))
    with Image.open(ROOT/'icons/berries.png') as pickup:
        im.alpha_composite(pickup.resize((12, 12), Image.Resampling.NEAREST), (98, 36))
    return im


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
    walk_panel_height = 654
    pack = json.loads((ROOT.parent/'data/goods.json').read_text(encoding='utf-8'))['goods']
    pack.sort(key=lambda good: good['id'] in ('pickaxe', 'axe'))
    pack_panel_height = 86 + 166 * ((len(pack) + 3) // 4)
    round7_panel_height = 1430
    catalogue_height = 2224 + walk_panel_height + pack_panel_height
    foraging_y = catalogue_height + round7_panel_height
    im=blank(W,foraging_y+299,'W')
    pen=ImageDraw.Draw(im)
    pen.fontmode='1'
    font_dir = Path(os.environ.get('FRONTIER_ART_FONT_DIR', '/usr/share/fonts/truetype/dejavu'))
    def font(name,sz):
        source = font_dir/(name+'.ttf')
        if not source.is_file() and os.name == 'nt' and 'FRONTIER_ART_FONT_DIR' not in os.environ:
            windows_fonts = Path(os.environ['WINDIR'])/'Fonts'
            source = windows_fonts/('georgia.ttf' if name == 'DejaVuSerif' else 'consola.ttf')
        return ImageFont.truetype(source,sz)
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
    section(903,'Trade goods',f'{len(pack)} ICONS   /   16 × 16')
    for i,good in enumerate(pack):
        name=good['id']
        x=28+((2*i+1)*(W-56))//(2*len(pack))
        display('icons',name,x,1020,True,True)
        txt(x,1035,name,small,'D','mt')
    section(1080,'Creatures','STANDING POSE   /   WALK CYCLES FACING DOWN · LEFT · RIGHT · UP')
    for i,name in enumerate(n for n in travellers.ACTORS if n != 'player'):
        x=29+i*243
        rect(im,(x,1130,x+236,1472),'I')
        display('sprites',name,x+118,1201,True,True)
        display('sprites',name+'_walk',x+118,1211,True)
        txt(x+118,1480,name,small,'D','mt')
        txt(x+118,1497,name+'_walk',small,'R','mt')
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

    # Move the back catalogue down to make room for the merchant studies.
    im.paste(im.crop((0,101,W,2224)), (0,101+walk_panel_height))
    rect(im,(0,101,W,100+walk_panel_height),'W')
    section(120,'Merchant on foot','12 × 16 PER CEL   /   DIRECTION STRIPS AT 8×')
    txt(28,184,'player_walk  /  4×',mono,'D')
    rect(im,(28,213,419,476),'I')
    display('sprites','player_walk',32,217)
    txt(28,508,'torch_held  /  4×',mono,'D')
    display('sprites','torch_held',28,553)
    txt(224,508,'Trade icon  /  4×',mono,'D')
    display('icons','torch',224,537)
    txt(28,625,'Static merchant',mono,'D')
    display('sprites','player',28,658)
    txt(224,625,'Idle with torch',mono,'D')
    phases = ('R contact', 'Down', 'Passing', 'Up', 'L contact', 'Down', 'Passing', 'Up')
    for col, label in enumerate(phases):
        txt(518+97*col,184,label,small,'D','mt')
    with Image.open(ROOT/'sprites/player_walk.png') as walk:
        idle = walk.crop((0,0,12,16))
        held = blank(16,19)
        held.alpha_composite(idle,(3,3))
        with Image.open(ROOT/'sprites/torch_held.png') as torch:
            held.alpha_composite(torch.crop((0,0,5,12)),(2,3))
        im.alpha_composite(held.resize((64,76),Image.Resampling.NEAREST),(224,646))
        for row, direction in enumerate(('Down','Left','Right','Up')):
            top = 207+row*134
            txt(462,top+58,direction,small,'R','rt')
            for col in range(8):
                x = 470+col*97
                frame = walk.crop((12*col,16*row,12*col+12,16*row+16))
                rect(im,(x,top,x+95,top+127),'I')
                im.alpha_composite(frame.resize((96,128),Image.Resampling.NEAREST),(x,top))
                line(im,[(x,top+128),(x+95,top+128)],'s')

    im.paste(im.crop((0,101,W,2224+walk_panel_height)), (0,101+pack_panel_height))
    rect(im,(0,101,W,100+pack_panel_height),'W')
    section(120,'Pack','32 × 32 SPRITES BESIDE 16 × 16 TRADE ICONS   /   BOTH AT 4×')
    for i, good in enumerate(pack):
        x, y = 28 + (i % 4) * 304, 171 + (i // 4) * 166
        pen.rectangle((x, y, x + 287, y + 139), fill=PACK_SLOT)
        display('items',good['id'],x+36,y+6)
        display('icons',good['id'],x+190,y+38)
        txt(x+144,y+146,good['name'],mono,'D','mt')

    im.paste(im.crop((0,101,W,catalogue_height)), (0,101+round7_panel_height))
    rect(im,(0,101,W,100+round7_panel_height),'W')
    section(119,'Woodland and outcrops','ROUND 7   /   PROP STRIPS AT 4×')
    for name, x, y in (
        ('tree_large', 28, 168), ('pine', 430, 168),
        ('boulder', 28, 390), ('crag', 430, 390),
    ):
        rect(im, (x, y, x+387, y+193), 'h')
        display('sprites', name, x+194, y+192, center=True, bottom=True)
        txt(x+194, y+201, name, small, 'D', 'mt')
    forest = forest_sample().resize((384,416),Image.Resampling.NEAREST)
    im.alpha_composite(forest,(852,168))
    txt(1044,591,'Overlapping crowns',small,'D','mt')

    section(619,'Town buildings','MERCHANT, HOUSE AND INN SHOWN FOR SCALE')
    xx = 28
    for name, width in (
        ('player',76), ('house',176), ('house_b',176),
        ('house_c',204), ('inn',248), ('tavern',328),
    ):
        rect(im, (xx,667,xx+width-3,858), 'I')
        center = xx + (width-2)//2
        display('sprites',name,center,850,center=True,bottom=True)
        txt(center,869,name,small,'D','mt')
        xx += width

    section(909,'Street details','PAVING, STREET FURNITURE AND MINING TOOL')
    display('tiles','street',28,960)
    txt(28,1036,'street · four variants',small,'D')
    paving = blank(48,48)
    with Image.open(ROOT/'tiles/town_floor.png') as floor, Image.open(ROOT/'tiles/street.png') as street:
        tile_patch(paving, floor, ((0,2,1),))
        tile_patch(paving, street, ((2,1,3),(0,3,2)), (0,16))
    im.alpha_composite(paving.resize((192,192),Image.Resampling.NEAREST),(309,960))
    txt(28,1081,'Square paving and street',small,'D')
    line(im, [(211,1087),(296,1087)], 's')
    for i, name in enumerate(('barrel','crates','bench','planter','haybale')):
        x = 526 + i*91
        rect(im,(x,960,x+86,1089),'I')
        display('sprites',name,x+43,1049,center=True,bottom=True)
        txt(x+43,1066,name,small,'D','mt')
    pen.rectangle((982,960,1235,1089),fill=PACK_SLOT)
    display('items','pickaxe',997,961)
    display('icons','pickaxe',1153,993)
    txt(1108,1100,'pickaxe',small,'D','mt')

    section(1171,'Residents and travellers','DOWN · LEFT · RIGHT · UP   /   LEFT FOOT · STANDING · RIGHT FOOT')
    for i, name in enumerate(round7_people.BODIES):
        x = 28 + i*303
        rect(im,(x,1221,x+294,1484),'I')
        display('sprites',name,x+20,1225)
        display('sprites',name+'_walk',x+93,1225)
        for row, direction in enumerate(('Down','Left','Right','Up')):
            txt(x+246,1252+64*row,direction,small,'D')
        txt(x+42,1299,'Static',small,'R','mt')
        txt(x+147,1494,name+' / '+name+'_walk',small,'D','mt')

    section(foraging_y+12,'Foraging','TILE STRIPS AT 4×   /   WORLD SAMPLES AT 3×')
    for i, (name, label) in enumerate((('berry_bush', 'Fruiting'), ('berry_bush_bare', 'Picked'))):
        y = foraging_y + 66 + i*105
        rect(im,(28,y,283,y+63),'h')
        display('tiles',name,28,y)
        txt(28,y+72,label,small,'D')
    for x, ground, label in ((325, 'grass', 'Meadow'), (803, 'forest_floor', 'Forest floor')):
        sample = foraging_sample(ground).resize((432,192), Image.Resampling.NEAREST)
        im.alpha_composite(sample,(x,foraging_y+66))
        txt(x,foraging_y+267,label,small,'D')
    return im

if __name__=='__main__':
    terrain.build()
    settlement.build()
    travellers.build()
    transports.build()
    camp.build()
    goods.build()
    items.build()
    round7_props.build()
    round7_town.build()
    round7_people.build()
    foraging.build()
    palette()
    save(sheet(),'','contact_sheet')
