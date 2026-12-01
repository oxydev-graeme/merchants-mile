"""Validate the delivered files independently against docs/ART_SPEC.md."""
import json
import re
import sys
from pathlib import Path
from PIL import Image, ImageChops

ROOT = Path(__file__).resolve().parents[1]
PACK_SLOT = (42, 48, 60, 255)
spec = (ROOT.parent/'docs/ART_SPEC.md').read_text(encoding='utf-8')
tiles = spec.split('## Tiles:')[1].split('## Sprites:')[0]
sprites = spec.split('## Sprites:')[1].split('## Walk cycles')[0]
icons = spec.split('## Item icons:')[1].split('## Item sprites:')[0]
prop_section = spec.split('## Big props (round 7)')[1].split('## Town additions')[0]
town_section = spec.split('## Town additions (round 7)')[1].split('## Tiles (round 7)')[0]
new_tiles = spec.split('## Tiles (round 7)')[1].split('## Item (round 7)')[0]
foraging_section = spec.split('## Round 9: foraging')[1].split('## Round 10:')[0]
workshop_section = spec.split('## Round 10: workshops')[1].split('## Round 11:')[0]
wild_section = spec.split('## Round 11:')[1].split('## Round 12:')[0]
services_section = spec.split('## Round 12:')[1].split('\n## ')[0]
foraging_objects = re.findall(r'^\| (\w+) \| OBJECT',foraging_section,re.M)
wild_objects = re.findall(r'^\| (\w+) \|',wild_section.split('Goods (')[0],re.M)[1:]
wild_goods = re.findall(r'`(\w+)` \(',wild_section.split('Goods (')[1].split('Sprites (')[0])
new_items = re.findall(r'^`(\w+)`:', spec.split('## Item (round 7)')[1], re.M)
sprite_sizes = {name:(int(w), int(h)) for name,w,h in
                re.findall(r'^\| (\w+) \| (\d+)x(\d+) \|',sprites+town_section,re.M)}
workshop_sizes = {name:(int(w), int(h)) for name,w,h in
                  re.findall(r'^\| (\w+) \| (\d+)x(\d+) \|',workshop_section,re.M)}
wild_sizes = {name:(int(w), int(h)) for name,w,h in
              re.findall(r'^\| (\w+) \| (\d+)x(\d+) \|',wild_section,re.M)}
service_sizes = {name:(int(w), int(h)) for name,w,h in
                 re.findall(r'^\| (\w+) \| (\d+)x(\d+) \|',services_section,re.M)}
service_goods = re.findall(r'`(\w+)`', services_section.split('Goods (', 1)[1])
sprite_sizes.update(workshop_sizes)
sprite_sizes.update(wild_sizes)
sprite_sizes.update(service_sizes)
trader_name, trader_width, trader_height = re.search(
    r'^`(hired_trader)` \((\d+)x(\d+),',workshop_section,re.M).groups()
sprite_sizes[trader_name] = (int(trader_width), int(trader_height))
prop_strips = {name:(int(w), int(h), int(n)) for name,w,h,n in
               re.findall(r'^\| (\w+) \| (\d+)x(\d+) \| (\d+) \(', prop_section, re.M)}
tile_names = re.findall(r'^\| (\w+) \|',tiles,re.M)[1:]
tile_names += re.findall(r'^\| (\w+) \| GROUND:',new_tiles,re.M)
tile_names.extend(foraging_objects + wild_objects)
object_names = set(re.findall(r'^\| (\w+) \| OBJECT:',tiles,re.M))
object_names.update(foraging_objects + wild_objects)
icon_names = re.search(r'^([a-z_]+(?:, [a-z_]+)+)\.$',icons,re.M)[1].split(', ')
icon_names.extend(new_items + wild_goods + service_goods)
items = json.loads((ROOT.parent/'data/goods.json').read_text(encoding='utf-8'))['goods']
good_ids = {good['id'] for good in items}
# The spec assigns artwork in rounds. Other goods can use the game's fallback.
item_names = sorted(icon_names)
tile_size = tuple(map(int,re.search(r'Size \*\*(\d+)x(\d+)\*\*',tiles).groups()))
transport_names = ['pack_mule', 'camel', 'hand_cart', 'ox_wagon']
people_names = ['villager_a', 'villager_b', 'villager_c', 'pedlar', trader_name]
walk_names = 'player wolf ghoul night_hound bog_lurker sand_scorpion'.split() + transport_names + people_names
expected = {f'tiles/{n}.png':tile_size for n in tile_names}
expected.update({f'sprites/{n}.png':s for n,s in sprite_sizes.items()})
expected.update({f'sprites/{n}.png':(w*count,h) for n,(w,h,count) in prop_strips.items()})
walk_columns = {name: 8 if name == 'player' else 3 for name in walk_names}
expected.update({f'sprites/{n}_walk.png':(sprite_sizes[n][0]*walk_columns[n],sprite_sizes[n][1]*4)
                 for n in walk_names})
expected.update({f'icons/{n}.png':(16,16) for n in icon_names})
expected.update({f'items/{n}.png':(32,32) for n in item_names})
title_layers = ('sky','stars','clouds','far','mid','lights','glow','near','canopy')
title_expected = dict.fromkeys(title_layers, (1040,490))
title_expected.update({'logo':(392,132), 'caravan':(672,560), 'bridge_front':(100,42)})
title_offsets = {n:(28+530*(i%2),65+264*(i//2)) for i,n in enumerate(title_layers)}
title_offsets.update({'logo':(725,1121), 'caravan':(28,1402), 'bridge_front':(960,1670)})
title_palette_doc = (ROOT/'hd/PALETTE.md').read_text(encoding='utf-8')
title_palette = {tuple(bytes.fromhex(rgb))
                 for rgb in re.findall(r'`#([A-Fa-f0-9]{6})`', title_palette_doc)}
numbers = (len(tile_names), len(sprite_sizes), len(prop_strips), len(walk_names), len(icon_names))
assert numbers == (26,51,4,15,28), f'Unexpected inventory: {numbers}'
assert len(object_names)==12, 'Expected twelve object tiles in contract'
assert set(item_names) <= good_ids, 'Artwork item IDs are missing from goods.json'
centered_sprites = workshop_sizes.keys() | wild_sizes.keys() | service_sizes.keys()
palette_doc = (ROOT/'PALETTE.md').read_text(encoding='utf-8')
swatches = [tuple(bytes.fromhex(rgb)) for rgb in re.findall(r'`#([A-Fa-f0-9]{6})`',palette_doc)]
errors=[]

def check(condition, message):
    if not condition:
        errors.append(message)

def report(path, need, got, start):
    print(f'{path:<34} {need:>13} {got:>12}  {"PASS" if len(errors)==start else "FAIL"}')

def dims(size):
    return '×'.join(map(str,size))

def on_board(source, board, board_bytes, background=None):
    # Find a multicolour opaque run, then verify every opaque pixel in the
    # entire 4x image at each candidate location. Also match the slot
    # behind transparent pixels when a background is specified.
    choices=[]
    for y in range(source.height):
        row=[source.getpixel((x,y)) for x in range(source.width)]
        for run in re.finditer(r'1+',''.join('1' if p[3] else '0' for p in row)):
            pixels=row[run.start():run.end()]
            choices.append((len(set(pixels)),len(pixels),run.start(),y,pixels))
    if not choices:
        return False
    _,_,ax,ay,pixels=max(choices)
    needle=b''.join(bytes(p[:3])*4 for p in pixels)
    target=source.resize((source.width*4,source.height*4),Image.Resampling.NEAREST)
    mask=target.getchannel('A')
    if background is not None:
        slot = Image.new('RGBA', target.size, background)
        target = Image.alpha_composite(slot, target)
    rgb=target.convert('RGB')
    pos=0
    while (hit:=board_bytes.find(needle,pos))>=0:
        pos=hit+1
        if hit%3:
            continue
        y,x=divmod(hit//3, board.width)
        x-=4*ax
        y-=4*ay
        if x<0 or y<0 or x+target.width>board.width or y+target.height>board.height:
            continue
        crop=board.crop((x,y,x+target.width,y+target.height))
        delta=ImageChops.difference(rgb,crop)
        if background is None:
            delta = Image.composite(delta,Image.new('RGB',target.size),mask)
        if not delta.getbbox():
            return True
    return False

def check_wall(sprite, path):
    tile = 16
    alpha = sprite.getchannel('A')
    check(alpha.getbbox() == (0, 0, tile, sprite.height), path+' must span the segment')
    block = Image.new('RGBA', (3*tile, tile+sprite.height))
    for row in range(2):
        for col in range(3):
            block.alpha_composite(sprite, (col*tile, row*tile))
    # The top silhouette can expose ground. The overlapping row and both
    # side joins must cover the ground through the body of the wall.
    body = block.getchannel('A').crop((0, sprite.height-tile, block.width, block.height))
    check(body.getextrema() == (255,255), path+' leaves gaps in the tiled wall')
    check(on_board(block, board, board_bytes), path+' missing its 3×2 tiled sample')


def check_prop_variants(sprite, path, layout):
    width, height, count = layout
    silhouettes = set()
    for i in range(count):
        alpha = sprite.getchannel('A').crop((i*width, 0, (i+1)*width, height))
        check(alpha.getextrema() == (0,255), f'{path} variant {i+1} needs transparency and artwork')
        center = width//2
        base = alpha.crop((center-1, height-1, center+1, height))
        check(base.getbbox(), f'{path} variant {i+1} needs a bottom-centre anchor')
        silhouettes.add(alpha.tobytes())
    check(len(silhouettes) == count, path+' repeats a silhouette')


def perimeter(tile):
    width, height = tile.size
    return tuple(tile.getpixel((x,y)) for y in range(height) for x in range(width)
                 if x in (0,width-1) or y in (0,height-1))


def check_wild_states():
    for name in ('herb_patch', 'glowcap'):
        full = ROOT/'tiles'/f'{name}.png'
        bare = ROOT/'tiles'/f'{name}_bare.png'
        if not full.is_file() or not bare.is_file():
            continue
        with Image.open(full) as grown, Image.open(bare) as picked:
            for i in range(4):
                box = (16*i, 0, 16*(i+1), 16)
                grown_alpha = grown.crop(box).getchannel('A')
                picked_alpha = picked.crop(box).getchannel('A')
                footprint = (0, 13, 16, 16)
                check(grown_alpha.crop(footprint).tobytes() == picked_alpha.crop(footprint).tobytes(),
                      f'{name} variant {i+1} shifted its contact footprint')
                check(grown_alpha.getbbox() and picked_alpha.getbbox() and
                      picked_alpha.getbbox()[1] > grown_alpha.getbbox()[1],
                      f'{name} variant {i+1} must be shorter after gathering')
    for name in ('wreck', 'abandoned_camp'):
        before = ROOT/'sprites'/f'{name}.png'
        after = ROOT/'sprites'/f'{name}_searched.png'
        if not before.is_file() or not after.is_file():
            continue
        with Image.open(before) as stocked, Image.open(after) as searched:
            upper = (0, 0, stocked.width, 8)
            check(stocked.crop(upper).tobytes() == searched.crop(upper).tobytes(),
                  f'{name} changed its upper structure after searching')
            check(stocked.tobytes() != searched.tobytes(), f'{name} has identical search states')


def check_title(board):
    title_y = board.height - 2130
    for name, size in title_expected.items():
        path = f'title/{name}.png'
        start = len(errors)
        if not (ROOT/path).is_file():
            check(False, 'Missing ' + path)
            report(path,dims(size),'missing',start)
            continue
        with Image.open(ROOT/path) as im:
            check(im.format == 'PNG' and im.mode == 'RGBA', path+' must be RGBA PNG')
            check(im.size == size, path+' has the wrong dimensions')
            pixels = set(im.getdata())
            check({p[:3] for p in pixels if p[3]} <= title_palette, path+' uses an unlisted HD colour')
            alpha = {p[3] for p in pixels}
            if name == 'glow':
                check(min(alpha)==0 and 0<max(alpha)<255, path+' needs soft alpha')
            elif name in ('near','canopy','caravan'):
                check(min(alpha)==0 and max(alpha)==255, path+' needs artwork and transparent gutters')
            else:
                check(alpha == ({255} if name == 'sky' else {0,255}), path+' has incorrect transparency')
            if name == 'caravan' and im.size == size:
                for row, count in enumerate((8,6,8,6,4,12,12,12,4,6,4,6,4,8)):
                    frames = [im.crop((56*c,40*row,56*(c+1),40*(row+1))) for c in range(12)]
                    check(all(c.getchannel('A').getbbox() for c in frames[:count]),
                          f'{path} row {row} needs {count} active cels')
                    check(len({c.tobytes() for c in frames[:count]})==count,
                          f'{path} row {row} has repeated cels')
                    check(not any(c.getchannel('A').getbbox() for c in frames[count:]),
                          f'{path} row {row} has artwork outside the loop')
            x, offset_y = title_offsets[name]
            asset = im.resize((520,245),Image.Resampling.NEAREST) if name in title_layers else im
            backing = Image.new('RGBA', asset.size, swatches[0] + (255,))
            backing.alpha_composite(asset)
            crop = board.crop((x,title_y+offset_y,x+asset.width,title_y+offset_y+asset.height))
            check(crop.tobytes() == backing.convert('RGB').tobytes(),
                  path+' is missing or altered on contact sheet')
            report(path,dims(size),dims(im.size),start)
    title_paths = {p.stem for p in (ROOT/'title').glob('*.png')}
    check(title_paths == set(title_expected), 'title inventory differs')


print(f'{"File":<34} {"Required":>13} {"Actual":>12}  Result')
print('-'*67)

if sys.argv[1:] == ['--title-only']:
    with Image.open(ROOT/'contact_sheet.png') as title_board:
        check(title_board.mode=='RGBA' and title_board.getchannel('A').getextrema()==(255,255),
              'contact sheet must be opaque RGBA')
        check_title(title_board.convert('RGB'))
    if errors:
        raise SystemExit('\n'.join(errors))
    print(f'Verified {len(title_expected)} title PNGs, HD palette, dimensions, motion cels, and contact-sheet placements.')
    raise SystemExit


palette=Image.open(ROOT/'palette.png')
check(palette.mode=='RGBA' and palette.size==(len(swatches),1),'palette dimensions or mode')
check(list(palette.getdata())==[p+(255,) for p in swatches],'palette order differs from Markdown')
check(len(swatches)==len(set(swatches))==32,'palette must contain 32 unique swatches')
report('palette.png',dims((len(swatches),1)),dims(palette.size),0)
allowed=set(swatches)
board_asset=Image.open(ROOT/'contact_sheet.png')
board=board_asset.convert('RGB')
board_bytes=board.tobytes()
board_ok=True
fruiting_shapes = []
for path,size in expected.items():
    start=len(errors)
    if not (ROOT/path).is_file():
        errors.append('Missing '+path)
        report(path,dims(size),'missing',start)
        continue
    with Image.open(ROOT/path) as im:
        check(im.format=='PNG' and im.mode=='RGBA',path+' must be RGBA PNG')
        check(im.size==size,path+' has the wrong dimensions')
        rgba = im.convert('RGBA')
        px=set(rgba.getdata())
        check({p[:3] for p in px if p[3]}<=allowed,path+' uses an unlisted colour')
        alphas={p[3] for p in px}
        if path.startswith('tiles/'):
            frames = [im.crop((x,0,x+16,16)) for x in (0,16,32,48)]
            if Path(path).stem in object_names:
                for i,frame in enumerate(frames):
                    frame_alpha = set(frame.getchannel('A').getdata())
                    check(frame_alpha=={0,255}, f'{path} variant {i+1} needs binary transparency')
            else:
                check(alphas=={255},path+' ground must be opaque')
            if path == 'tiles/street.png':
                check(len({perimeter(frame) for frame in frames}) == 1,
                      path+' variants must share the same edges')
            if path in ('tiles/berry_bush.png', 'tiles/berry_bush_bare.png'):
                shapes = [frame.getchannel('A').tobytes() for frame in frames]
                check(len(set(shapes)) == 4, path+' needs four distinct silhouettes')
                if path == 'tiles/berry_bush.png':
                    fruiting_shapes = shapes
                else:
                    check(shapes == fruiting_shapes, path+' must match the fruiting silhouettes in order')
            if Path(path).stem in wild_objects:
                shapes = {frame.getchannel('A').tobytes() for frame in frames}
                check(len(shapes) == 4, path+' needs four distinct silhouettes')
            check(len({f.tobytes() for f in frames})==4,path+' contains repeated variants')
        else:
            check(alphas=={0,255},path+' needs binary transparency')
        if path.startswith('sprites/'):
            if path.endswith('_walk.png'):
                name = Path(path).stem.removesuffix('_walk')
                cols = walk_columns[name]
                w,h = sprite_sizes[name]
                standings=[]
                for r in range(4):
                    poses=[]
                    for c in range(cols):
                        frame=im.crop((w*c,h*r,w*(c+1),h*(r+1)))
                        poses.append(frame.tobytes())
                        alpha=frame.getchannel('A')
                        check(alpha.getextrema()==(0,255),f'{path} frame {r},{c} needs transparency and artwork')
                        check(alpha.crop((0,h-1,w,h)).getbbox(),f'{path} frame {r},{c} floats')
                        if c == (0 if name == 'player' else 1):
                            standings.append(frame.tobytes())
                    check(len(set(poses))==cols,f'{path} row {r} repeats a pose')
                check(len(set(standings))==4,f'{path} repeats a direction')
                if name in people_names and (ROOT/'sprites'/f'{name}.png').is_file():
                    with Image.open(ROOT/'sprites'/f'{name}.png') as idle:
                        check(standings[0]==idle.tobytes(),path+' front idle differs from its static sprite')
            elif Path(path).stem == 'torch_held':
                flames = []
                handles = []
                for i in range(3):
                    frame = im.crop((5*i,0,5*i+5,12))
                    check(frame.getpixel((2,11))[3]==255,f'{path} frame {i} needs a centred grip')
                    flames.append(frame.crop((0,0,5,5)).tobytes())
                    handles.append(frame.crop((0,5,5,12)).tobytes())
                check(len(set(flames))==3,path+' needs three distinct flames')
                check(len(set(handles))==1,path+' handle shifts between frames')
            elif Path(path).stem in prop_strips:
                check_prop_variants(rgba,path,prop_strips[Path(path).stem])
            else:
                bounds = rgba.getchannel('A').getbbox()
                check(bounds and bounds[3]==im.height,path+' floats')
                if Path(path).stem in centered_sprites:
                    center = im.width // 2
                    base = rgba.getchannel('A').crop((center-1, im.height-1, center+1, im.height))
                    check(base.getbbox(),path+' needs a bottom-centre anchor')
            if Path(path).stem in ('palisade', 'stone_wall') and im.size == size:
                check_wall(im, path)
        in_pack = path.startswith(('items/', 'icons/'))
        background = PACK_SLOT if in_pack else None
        appears=on_board(rgba,board,board_bytes,background)
        check(appears,path+' missing or incorrectly scaled on contact sheet')
        board_ok=board_ok and appears
        report(path,dims(size),dims(im.size),start)
check_title(board)
start=len(errors)
check(board_asset.mode=='RGBA' and board_asset.getchannel('A').getextrema()==(255,255),
      'contact sheet must be opaque RGBA')
check(board_ok,'contact sheet does not show all game assets at 4×')
report('contact_sheet.png','4× artwork',dims(board.size),start)
for folder in ('tiles','sprites','icons','items'):
    paths={p.relative_to(ROOT).as_posix() for p in (ROOT/folder).glob('*.png')}
    check(paths=={p for p in expected if p.startswith(folder+'/')},folder+' inventory differs')
check_wild_states()
for folder in ('icons', 'items'):
    for tool in ('axe', 'pickaxe'):
        iron_path = ROOT/folder/f'{tool}.png'
        steel_path = ROOT/folder/f'steel_{tool}.png'
        if iron_path.is_file() and steel_path.is_file():
            with Image.open(iron_path) as iron, Image.open(steel_path) as steel:
                check(iron.size == steel.size and
                      iron.getchannel('A').tobytes() == steel.getchannel('A').tobytes(),
                      f'{folder}/steel_{tool}.png changed the iron tool silhouette')
                check(iron.tobytes() != steel.tobytes(),
                      f'{folder}/steel_{tool}.png duplicates the iron tool')
if errors:
    raise SystemExit('\n'.join(errors))
print(f'Verified {len(title_expected)} title PNGs, HD palette, dimensions, motion cels, and contact-sheet placements.')
print(f'\nVerified {len(expected)} game PNGs, palette order, all 4× placements, and both 3×2 walls.')
