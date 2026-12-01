"""Rebuild the native artwork and the labelled review board."""
import json
import os
import sys
sys.dont_write_bytecode = True
from atelier import *
from PIL import ImageFont
import terrain, travellers, settlement, goods, transports, camp, items, foraging
import round7_people, round7_props, round7_town, round10, round11, round12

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


def workshop_sample():
    im = blank(160, 64)
    with Image.open(ROOT/'tiles/forest_floor.png') as floor:
        tile_patch(im, floor, (
            (0,2,1,3,2,1,0,3,2,0), (3,1,0,2,3,1,2,1,0,3),
            (2,0,3,1,0,2,1,0,3,1), (0,3,1,2,1,3,0,2,1,2),
        ))
    for name, x, base in (
        ('tent', 15, 24), ('forge', 51, 28), ('loom', 88, 26), ('smokehouse', 127, 29),
        ('chest', 26, 44), ('campfire', 65, 48), ('brewery', 114, 53),
        ('player', 38, 60), ('pedlar', 142, 45), ('hired_trader', 151, 58),
    ):
        with Image.open(ROOT/'sprites'/f'{name}.png') as sprite:
            im.alpha_composite(sprite, (x-sprite.width//2, base-sprite.height))
    with Image.open(ROOT/'icons/smoked_fish.png') as pickup:
        im.alpha_composite(pickup.resize((12,12), Image.Resampling.NEAREST), (88,42))
    return im


def wild_sample(ground, objects, sprites, pickups):
    im = blank(192, 64)
    with Image.open(ROOT/'tiles'/f'{ground}.png') as floor:
        tile_patch(im, floor, (
            (0,2,1,3,2,1,0,3,2,0,1,3), (3,1,0,2,3,1,2,1,0,3,2,0),
            (2,0,3,1,0,2,1,0,3,1,3,2), (0,3,1,2,1,3,0,2,1,2,0,1),
        ))
    for name, variant, x, y in objects:
        with Image.open(ROOT/'tiles'/f'{name}.png') as strip:
            left = 16 * variant
            im.alpha_composite(strip.crop((left, 0, left+16, 16)), (x, y))
    for name, x, base in sprites:
        with Image.open(ROOT/'sprites'/f'{name}.png') as sprite:
            im.alpha_composite(sprite, (x - sprite.width//2, base - sprite.height))
    for name, x, y in pickups:
        with Image.open(ROOT/'icons'/f'{name}.png') as icon:
            im.alpha_composite(icon.resize((12, 12), Image.Resampling.NEAREST), (x, y))
    return im


def town_services_sample():
    im = blank(400, 80)
    with (Image.open(ROOT/'tiles/grass.png') as grass,
          Image.open(ROOT/'tiles/street.png') as street,
          Image.open(ROOT/'tiles/town_floor.png') as square):
        for row, strip in enumerate((grass, grass, grass, street, square)):
            variants = tuple((x + x//4 + row*3) % 4 for x in range(25))
            tile_patch(im, strip, (variants,), (0, row*16))
    for name, x, base in (
        ('house', 19, 47), ('smithy', 60, 47), ('inn', 109, 48),
        ('stable', 160, 48), ('tavern', 215, 48), ('trading_house', 267, 47),
        ('workshop_hall', 308, 47), ('market_stall', 347, 52), ('notice_board', 382, 53),
        ('lamp_post', 95, 65), ('player', 177, 74), ('well', 221, 71),
    ):
        with Image.open(ROOT/'sprites'/f'{name}.png') as sprite:
            im.alpha_composite(sprite, (x-sprite.width//2, base-sprite.height))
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
    W=1360
    walk_panel_height = 654
    goods_data = json.loads((ROOT.parent/'data/goods.json').read_text(encoding='utf-8'))['goods']
    pack = [good for good in goods_data if (ROOT/'items'/f"{good['id']}.png").is_file()]
    pack.sort(key=lambda good: good['id'] in ('pickaxe', 'axe'))
    pack_panel_height = 86 + 166 * ((len(pack) + 3) // 4)
    round7_panel_height = 1430
    catalogue_height = 2224 + walk_panel_height + pack_panel_height
    foraging_y = catalogue_height + round7_panel_height
    workshops_y = foraging_y + 299
    wild_y = workshops_y + 397
    services_y = wild_y + 690
    title_y = services_y + 664
    im=blank(W,title_y+2130,'W')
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
    trade_label=font('DejaVuSansMono',10)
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
    trade_goods = [good for good in pack if good['id'] not in (*round11.CARGO, *round12.CARGO)]
    section(903,'Trade goods',f'{len(trade_goods)} ICONS   /   16 × 16')
    for i,good in enumerate(trade_goods):
        name=good['id']
        x=28+((2*i+1)*(W-56))//(2*len(trade_goods))
        display('icons',name,x,1020,True,True)
        txt(x,1035,name,trade_label,'D','mt')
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

    section(workshops_y+12,'Workshops and hired traders','SPRITES AT 4×   /   CAMP AT 3×')
    for i, name in enumerate(round10.WORKSHOPS):
        x = 28 + 124*i
        rect(im,(x,workshops_y+66,x+119,workshops_y+150),'I')
        display('sprites',name,x+60,workshops_y+146,center=True,bottom=True)
        txt(x+60,workshops_y+159,name,small,'D','mt')
    sample = workshop_sample().resize((480,192), Image.Resampling.NEAREST)
    im.alpha_composite(sample,(28,workshops_y+183))

    rect(im,(542,workshops_y+66,829,workshops_y+341),'I')
    display('sprites','hired_trader',558,workshops_y+75)
    display('sprites','pedlar',558,workshops_y+161)
    display('sprites','hired_trader_walk',621,workshops_y+75)
    for row, direction in enumerate(('Down','Left','Right','Up')):
        txt(777,workshops_y+101+64*row,direction,small,'D')
    txt(582,workshops_y+143,'Hired',small,'D','mt')
    txt(582,workshops_y+229,'Pedlar',small,'D','mt')
    txt(693,workshops_y+350,'Left foot · Standing · Right foot',small,'D','mt')

    for row, name in enumerate(('fish', 'smoked_fish')):
        y = workshops_y + 66 + row * 155
        pen.rectangle((857,y,1235,y+137),fill=PACK_SLOT)
        display('items',name,878,y+5)
        display('icons',name,1031,y+37)
        txt(1117,y+61,name.replace('_',' ').capitalize(),mono,'W')

    section(wild_y+12, 'Wild finds and wayside landmarks', 'ROUND 11   /   SPRITES AT 4×')
    for i, name in enumerate(('herb_patch', 'herb_patch_bare', 'glowcap', 'glowcap_bare', 'gem_rock')):
        x, y = 28 + (i//2)*408, wild_y + 65 + (i%2)*91
        rect(im, (x, y, x+255, y+63), 'h')
        display('tiles', name, x, y)
        txt(x, y+69, name, small, 'D')
    for i, name in enumerate(('apothecary', 'ruin', 'shrine', 'wreck', 'wreck_searched',
                              'abandoned_camp', 'abandoned_camp_searched')):
        x, y = 28 + i*173, wild_y+251
        rect(im, (x, y, x+164, y+150), 'I')
        display('sprites', name, x+82, y+148, center=True, bottom=True)
        txt(x+82, y+158, name, trade_label, 'D', 'mt')
    hills = wild_sample('hills', (
        ('rock', 2, 27, 19), ('tall_grass', 1, 3, 43), ('herb_patch', 2, 15, 34),
        ('flowers', 2, 58, 15), ('herb_patch_bare', 2, 48, 42),
        ('gem_rock', 1, 73, 37), ('rock', 3, 166, 10),
    ), (
        ('house', 26, 33), ('apothecary', 54, 30), ('ruin', 98, 40),
        ('wreck', 133, 43), ('player', 109, 56), ('wreck_searched', 167, 55),
    ), (('herbs', 62, 48), ('gems', 92, 51)))
    woods = wild_sample('forest_floor', (
        ('glowcap', 0, 4, 33), ('glowcap_bare', 0, 36, 44),
        ('berry_bush', 1, 90, 13), ('glowcap', 3, 110, 39), ('tall_grass', 2, 174, 45),
    ), (
        ('tent', 23, 26), ('abandoned_camp', 63, 28), ('shrine', 94, 39),
        ('abandoned_camp_searched', 142, 31), ('forge', 169, 24),
        ('brewery', 152, 60), ('smokehouse', 177, 43), ('player', 70, 56),
    ), (('glowcap', 22, 51),))
    for x, sample, label in (
        (28, hills, 'Hills · terrain and landmarks at 3×'),
        (660, woods, 'Forest floor · camps and pickups at 3×'),
    ):
        im.alpha_composite(sample.resize((576, 192), Image.Resampling.NEAREST), (x, wild_y+448))
        txt(x, wild_y+650, label, small, 'D')

    section(services_y+12, 'Town services', 'ROUND 12   /   SPRITES AT 4×   /   STREET AT 3×')
    for i, name in enumerate(round12.BUILDINGS):
        x, y = 28 + i*304, services_y+64
        rect(im, (x,y,x+287,y+166), 'I')
        display('sprites', name, x+144, y+164, center=True, bottom=True)
        txt(x+144,y+176,name,small,'D','mt')
    street = town_services_sample().resize((1200,240), Image.Resampling.NEAREST)
    im.alpha_composite(street, (28,services_y+264))

    section(services_y+529, 'Iron and steel', 'PACK SPRITES AT 2×   /   ICONS AT 3×')
    for i, name in enumerate(('axe', 'steel_axe', 'pickaxe', 'steel_pickaxe', 'sword', 'steel_sword')):
        x, y = 28 + (i//2)*408 + (i%2)*198, services_y+574
        pen.rectangle((x,y,x+193,y+63),fill=PACK_SLOT)
        for folder, offset, scale in (('items', 24, 2), ('icons', 119, 3)):
            with Image.open(ROOT/folder/f'{name}.png') as gear:
                size = gear.width*scale
                im.alpha_composite(gear.resize((size,size), Image.Resampling.NEAREST),
                                   (x+offset,y+(64-size)//2))
        label = 'Iron sword' if name == 'sword' else name.replace('_',' ').capitalize()
        txt(x+97,y+70,label,small,'D','mt')
    section(title_y+12, "Merchant's Mile title", 'HD PALETTE   /   DUSK PANORAMA')
    layers = ('sky','stars','clouds','far','mid','lights','glow','near','canopy')
    assets = {}
    for name in layers + ('caravan','logo','bridge_front'):
        with Image.open(ROOT/'title'/f'{name}.png') as asset:
            assets[name] = asset.copy()
    for i, name in enumerate(layers):
        x, y = 28 + 530*(i%2), title_y+65+264*(i//2)
        rect(im, (x,y,x+519,y+244), 'K')
        im.alpha_composite(assets[name].resize((520,245), Image.Resampling.NEAREST), (x,y))
        txt(x,y-16,name+' at 0.5x',small,'D')
    for name, x, y, label in (
        ('caravan',28,title_y+1402,'Motion atlas'),
        ('logo',725,title_y+1121,'Wordmark'),
        ('bridge_front',960,title_y+1670,'Bridge foreground'),
    ):
        asset = assets[name]
        rect(im, (x,y,x+asset.width-1,y+asset.height-1), 'K')
        im.alpha_composite(asset,(x,y))
        txt(x,y-16,label+' at 1x',small,'D')
    scene = blank(1040,490)
    for name in ('sky','stars','clouds','far','mid','near','glow','lights'):
        scene.alpha_composite(assets[name])
    for row,x,y in ((0,359,291),(1,396,289),(2,546,276),(3,575,275),(12,352,345)):
        cel = assets['caravan'].crop((0,row*40,56,(row+1)*40))
        scene.alpha_composite(cel,(200+x-28,65+y-38))
    scene.alpha_composite(assets['bridge_front'],(382,354))
    scene.alpha_composite(assets['canopy'])
    scene.alpha_composite(assets['logo'],(324,65))
    im.alpha_composite(scene.crop((200,65,840,425)),(710,title_y+1280))
    txt(710,title_y+1264,'16:9 composition at 1x',small,'D')
    motion_rows = ('Player','Ox wagon','Pedlar','Pack mule','Hand cart','Crow','Gull','Sparrow',
                   'Leaves','Smoke','Butterfly','Water glint','Campfire','Hired trader')
    for row, label in enumerate(motion_rows):
        if row >= 7:
            txt(725,title_y+1402+40*row,label,small,'D')
    txt(28,title_y+1994,'Motion rows in order',small,'D')
    txt(28,title_y+2016,', '.join(motion_rows),small,'D')
    return im

if __name__=='__main__':
    if sys.argv[1:] == ['--title-only']:
        save(sheet(),'','contact_sheet')
        raise SystemExit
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
    round10.build()
    round11.build()
    round12.build()
    palette()
    save(sheet(),'','contact_sheet')
